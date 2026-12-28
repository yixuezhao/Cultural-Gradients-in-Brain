function [fig, varargout] = draw_surface_bluewhitered_sig_ROIs(surface_to_plot, data_to_plot, hemisphere, medial_wall, with_medial, clims, sig_targetlabel, roi_blue_name, roi_pink_name, bwith)
% draw_surface_bluewhitered_withboundary_withsig
% sig_targetlabel: 通过 FDR 的 ROI ID 列表 (int向量)
% roi_blue_name / roi_pink_name: 指定标记的 ROI 名称 (string/cell)

%% 1. 颜色与基础参数设置
colormp_1_deep;
mycolor = [230/255, 230/255, 230/255; mycolor];

bluebound_hex = '#344F80'; % 蓝色标记
pinkbound_hex = '#8073ac'; % 粉色标记
sig_color = hex2rgb('#ffffbf');       % 显著区域(sig)用黑色
base_boundary_color = hex2rgb('#e0e0e0'); % 普通边界浅灰色

if nargin < 10 || isempty(bwith), bwith = 0.01; end
sig_linewidth = 1.5; % 你要求的1跟sig一样"的线宽

roi_linewidth = 2;

%% 2. ROI 名称到 ID 的映射处理 (保持你的正则逻辑)
if ~exist('brain_var','var'), load(fullfile(fileparts(mfilename('fullpath')),'brain_var.mat'),'brain_var'); end

% 清理 brain_var 中的后缀以便匹配
clean_expr = '^[lr]h_(.*)_thickness$';
all_rois_clean = regexprep(brain_var, clean_expr, '$1');

% 找到该半球所有需要画细线的 ID
targetlabel = surface_to_plot.label(ismember(surface_to_plot.struct_names, all_rois_clean));
targetlabel = unique(targetlabel(targetlabel > 0));

% 处理蓝色和粉色指定 ROI 的 ID 映射
% 传入的若是名称，则转换；若是 ID 则保持
roi_blue_id = [];
if ~isempty(roi_blue_name)
    roi_blue_id = unique(surface_to_plot.label(ismember(surface_to_plot.struct_names, regexprep(roi_blue_name, clean_expr, '$1'))));
end

roi_pink_id = [];
if ~isempty(roi_pink_name)
    roi_pink_id = unique(surface_to_plot.label(ismember(surface_to_plot.struct_names, regexprep(roi_pink_name, clean_expr, '$1'))));
end

%% 3. 开始绘图
if nargin < 5, with_medial = 1; end
if isempty(medial_wall), medial_wall = find(surface_to_plot.label == 0); end

data_to_plot(medial_wall) = -100;
fig = figure('Position', [200 200 900 400], 'Color', 'w');

% 定义视图角度
if strcmpi(hemisphere, 'lh'), views = {[-90 0], [90 0]};
else, views = {[90 0], [-90 0]}; end

ax_pos = {[0.05 0.1 0.4 0.8], [0.52 0.1 0.4 0.8]};
boundary_method = 'midpoint';

for i = 1:2
    ax = axes('Position', ax_pos{i});
    obj = patch('Vertices', surface_to_plot.vertices, 'Faces', surface_to_plot.faces, ...
                'FaceVertexCData', data_to_plot, 'EdgeColor', 'none', 'FaceColor', 'interp');
    view(views{i});
    hold on;
    
    % --- 第一层：绘制全脑普通细边框 ---
    for r = 1:length(targetlabel)
        B = roi_midpoint_segments(surface_to_plot.vertices, surface_to_plot.faces, surface_to_plot.label == targetlabel(r), boundary_method);
        for b = 1:length(B)
            plot3(B{b}(:,1), B{b}(:,2), B{b}(:,3), 'Color', base_boundary_color, 'LineWidth', bwith, 'Clipping', 'off');
        end
    end
    
    % --- 第二层：绘制显著性 (sig) 黑边框 ---
    if ~isempty(sig_targetlabel)
        for r = 1:length(sig_targetlabel)
            B_sig = roi_midpoint_segments(surface_to_plot.vertices, surface_to_plot.faces, surface_to_plot.label == sig_targetlabel(r), boundary_method);
            for b = 1:length(B_sig)
                plot3(B_sig{b}(:,1), B_sig{b}(:,2), B_sig{b}(:,3), 'Color', sig_color, 'LineWidth', sig_linewidth, 'Clipping', 'off');
            end
        end
    end
    
    % --- 第三层：绘制指定蓝色 ROI 边框 ---
    if ~isempty(roi_blue_id)
        for r = 1:length(roi_blue_id)
            B_blue = roi_midpoint_segments(surface_to_plot.vertices, surface_to_plot.faces, surface_to_plot.label == roi_blue_id(r), boundary_method);
            for b = 1:length(B_blue)
                plot3(B_blue{b}(:,1), B_blue{b}(:,2), B_blue{b}(:,3), 'Color', hex2rgb(bluebound_hex), 'LineWidth', roi_linewidth, 'Clipping', 'off');
            end
        end
    end
    
    % --- 第四层：绘制指定粉色 ROI 边框 ---
    if ~isempty(roi_pink_id)
        for r = 1:length(roi_pink_id)
            B_pink = roi_midpoint_segments(surface_to_plot.vertices, surface_to_plot.faces, surface_to_plot.label == roi_pink_id(r), boundary_method);
            for b = 1:length(B_pink)
                plot3(B_pink{b}(:,1), B_pink{b}(:,2), B_pink{b}(:,3), 'Color', hex2rgb(pinkbound_hex), 'LineWidth', roi_linewidth, 'Clipping', 'off');
            end
        end
    end
    
    caxis(clims); camlight('headlight'); material dull;
    colormap(ax, mycolor); axis off; axis image;
    if i == 1, varargout{1} = obj; else, varargout{2} = obj; end
end
end
