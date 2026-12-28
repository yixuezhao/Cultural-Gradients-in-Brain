function plotHorizontalViolinCorr_public(ax, null_dist, real_val, p_val, y_pos, color_violin)
% plotHorizontalViolinCorr 绘制一个横向的小提琴图
% 并根据显著性改变真实值点的颜色 (不显示星号)
%
% 输入:
%   ax            - 要绘制的坐标轴句柄
%   null_dist     - (nPerms x 1) 的null分布向量
%   real_val      - 真实的单个相关值
%   p_val         - 真实值的p值
%   y_pos         - 该小提琴图的垂直位置 (例如, 1, 2, 3...)
%   color_violin  - 小提琴的颜色 (RGB三元组)，默认为灰色

% --- 默认参数 ---
if nargin < 6
    color_violin = hex2rgb('#D9E3F3'); % 默认灰色
end

% --- 定义显著性颜色 (HEX转RGB) ---
% 显著 (Sig): #AB4D3E -> [171, 77, 62]
c_Sig = [171, 77, 62] / 255; 
% 不显著 (Not Sig)
c_NotSig = [113, 129, 158] / 255;

% 根据 p 值决定真实值的颜色
if p_val < 0.05
    current_color = c_Sig;    % 显著：深红/橙红
else
    current_color = c_NotSig; % 不显著：浅红
end

violin_width = 0.35; % 小提琴的最大半宽度
marker_size = 10;

hold(ax, 'on');

% --- 1. 绘制小提琴 (Null 分布) ---
[f, xi] = ksdensity(null_dist);
% 归一化 f，使其最大值为 1
f_normalized = f / max(f) * violin_width;

% 创建小提琴的 x 和 y 坐标
x_coords = [xi, fliplr(xi)];
y_coords = [y_pos + f_normalized, y_pos - fliplr(f_normalized)];

% 绘制 patch
patch(ax, x_coords, y_coords, color_violin, ...
      'FaceAlpha', 1, 'EdgeColor', 'none');

% --- 2. 绘制 Null 分布的中位数 ---
median_null = median(null_dist);
plot(ax, [median_null, median_null], [y_pos - violin_width, y_pos + violin_width], ...
     'Color', [0.2 0.2 0.2], 'LineWidth', 0.85);

% --- 3. 绘制真实值 (根据显著性变色) ---
plot(ax, real_val, y_pos, 'o', ...
    'MarkerFaceColor', current_color, ... % 使用上面判断好的颜色
    'MarkerEdgeColor', 'none', ...
    'MarkerSize', marker_size);

% --- 4. (已移除) 标注显著性星号 ---
% 原有的 text(...) 代码块已被删除

hold(ax, 'off');

end
