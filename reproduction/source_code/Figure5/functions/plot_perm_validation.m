function [h, p_val] = plot_perm_validation(null_dist, real_val, title_str, xlabel_str, isonetail)
% PLOT_PERM_VALIDATION 绘制置换检验验证图 (直方图 + KDE + 真实值线)
%
%用法:
%   plot_perm_validation(null_corrs, real_r, 'My Title', 'Correlation (X vs Y)')
%
% 输入:
%   null_dist   - [Nx1] 向量, 置换检验生成的零分布数据 (如 null_corrs)
%   real_val    - [Scalar] 标量, 真实观测到的相关系数值 (如 real_r)
%   title_str   - [String/Cell] 标题文本 (支持多行 Cell)
%   xlabel_str  - [String] X轴标签
if nargin < 5
    isonetail = 0;
end
% 1. 保持当前坐标轴 (允许用于 subplot)
hold on;

% 2. 绘制 Null 分布直方图
h = histogram(null_dist, 30, 'Normalization', 'pdf', ...
    'FaceColor', [0.85 0.85 0.85], ... % 浅灰色
    'EdgeColor', 'none', ...
    'DisplayName', 'Null Dist.');

% 3. 绘制拟合曲线 (KDE)
% 移除硬编码的 Bandwidth，让 MATLAB 根据数据范围自适应，更稳健
[f_kde, xi_kde] = ksdensity(null_dist);
plot(xi_kde, f_kde, 'Color', [0.3 0.3 0.3], 'LineWidth', 0.85, 'DisplayName', 'KDE Fit');

% 4. 智能确定 X 轴范围 (确保包含真实值和分布)
% 获取当前范围
current_xlim = get(gca, 'XLim');
% 扩展范围以囊括真实值，并留出 10% 的 buffer
x_min = min([current_xlim(1), real_val, min(null_dist)]);
x_max = max([current_xlim(2), real_val, max(null_dist)]);
range_span = x_max - x_min;
new_xlim = [x_min - 0.1*range_span, x_max + 0.1*range_span];
xlim(new_xlim);

% 5. 确定 Y 轴范围 (顶部留白写字)
current_ylim = get(gca, 'YLim');
max_y = current_ylim(2) * 1.05; % 留出 25% 空间
ylim([0, max_y]);

%     % 6. 计算 P 值 (双尾检验逻辑: abs >= abs)
%     p_val = mean(abs(null_dist) >= abs(real_val));
% 6. 计算 P 值 (修正版：适应非零中心分布)
% 逻辑：计算真实值在分布左侧和右侧的比例，取最小的一边 x 2

% 计算左尾概率 (Real 小于 Null 的比例)
p_val = permutation_p_absolute(null_dist,real_val);
% Current frozen two-sided statistic; Figure3 styling retained.
% --- 调试信息 (可选) ---
% fprintf('P_left: %.4f, P_right: %.4f, Final P: %.4f\n', p_left, p_right, p_val);
% 7. 绘制真实值垂线
if p_val < 0.05
    line_style = '-';
    line_width = 1.75;
else
    line_style = '--'; % 不显著用虚线
    line_width = 1.5;
end
plot([real_val real_val], [0, max_y], 'Color', [0.8500 0.3250 0.0980], 'LineWidth', line_width, 'LineStyle', line_style);

% 8. 标题生成 (含统计值)
if p_val == 0
    p_str = sprintf('\\it{p_{adv}} < %.4f', 1/length(null_dist));
else
    p_str = sprintf('\\it{p_{adv}} = %.4f', p_val);
end

% 处理负号显示 (美观用)
% r_str_raw = sprintf('obs val = %.3f', real_val);
% r_str = strrep(r_str_raw, '-', char(8211)); % En-dash
% stats_text = sprintf('%s, %s', r_str, p_str);

% 组合标题 (如果是 Cell 就不再包裹，如果是 String 就包裹)
if iscell(title_str)
    final_title = title_str;  %{sprintf('%s, %s', r_str, p_str)}
else
    final_title = {title_str;}; % sprintf('%s, %s', r_str, p_str)
end
stats_text = sprintf('%s', p_str);
% stats_text = sprintf('\\it{r} = %s, \\it{%s} %s', r_str, p_label, p_str);

% 4. 组合统计文本
% 格式: r = X.XX, p_spin = X.XX

% 5. 添加文本到图上 (右上角)
text(0.6, 0.92, stats_text, ...
    'Units', 'normalized', ...
    'FontSize', 7, ... % 字体稍大一点点
    'HorizontalAlignment', 'center', ... % 改为右对齐，靠右显示更整洁
    'VerticalAlignment', 'bottom', ...
    'Interpreter', 'tex', ...
    'BackgroundColor', 'none'); % 透明背景


title(['\fontsize{10.5}\rm' final_title]);
xlabel(xlabel_str, 'FontSize', 8);
ylabel('Probability Density', 'FontSize', 8);

% % 9. 智能文本标注 (Real Effect)
% % 逻辑：如果真实值在分布右侧，字写在左边；反之写在右边，防止出界
% dist_center = mean(null_dist);
% if real_val > dist_center
%     align_mode = 'right';
%     txt_offset = -0.02 * range_span;
% else
%     align_mode = 'left';
%     txt_offset = 0.02 * range_span;
% end

% text(real_val + txt_offset, max_y * 0.8, 'Real Effect', ...
%     'Color', 'r', 'FontSize', 6, 'FontWeight', 'bold', ...
%     'HorizontalAlignment', align_mode);

%     % 10. 标注 Math Artifact (在 KDE 最高点)
%     [max_kde_val, idx_max] = max(f_kde);
%     text(xi_kde(idx_max), max_kde_val + (max_y - max_kde_val)*0.1, 'null distribution', ...
%         'Color', [0.4 0.4 0.4], 'FontSize', 6, 'HorizontalAlignment', 'center');

% 11. 美化
box off;
axis square;
%     set(gca, 'TickDir', 'out', 'LineWidth', 0.85, 'FontSize', 8, 'TickLength', [0.1 0.1]);
nice_axis(gca)
end
