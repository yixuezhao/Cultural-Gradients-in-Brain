function splot_hemis_bound(X, Y, ColorScatter, ColorEdge, ColorLine, Colorbound, lhidx, p_spin, n_rot, target_xlim, custom_stats_text)
% SPLOT_HEMIS_BOUND 绘制分半球散点图并标注 Spin Test 统计量
%
% 输入参数:
%   p_spin (可选): Spin Test 计算出的 p 值。如果不传或为空，则使用皮尔逊相关 p 值。
%   n_rot  (可选): Spin Test 的置换次数 (例如 1000 或 10000)。用于处理 p=0 的显示。默认为 1000。
%   custom_stats_text (可选): 自定义显示的统计文字 (如 \beta = 0.457, p_{spin} = 0.006)

    % 定义数学减号 (Unicode 8722)，比键盘的连字符 '-' 更长更美观
    math_minus = char(8722);

    % 1. 绘制散点图
    scatter(X(lhidx), Y(lhidx), 'MarkerFaceColor', ColorScatter{1}, 'MarkerEdgeColor', ColorEdge, ...
        'MarkerFaceAlpha', 1, 'SizeData', 15);
    hold on;
    scatter(X(~lhidx), Y(~lhidx), 'MarkerFaceColor', ColorScatter{2}, 'MarkerEdgeColor', ColorEdge, ...
        'MarkerFaceAlpha', 1, 'SizeData', 15);
    
    % 2. 回归拟合（带置信区间）
    % 确保输入为列向量以防止 polyfit/fill 错误
    X = X(:); Y = Y(:);
    
    % 计算拟合
    [p_fit, S_fit] = polyfit(X, Y, 1);
    
    % 如果传入了 target_xlim 且不为空，先设置坐标轴范围
    % 这样下面的 xlim 就能获取到你想要的范围，拟合线也会铺满整个范围
    if nargin > 9 && ~isempty(target_xlim)
        xlim(target_xlim);
    end

    % 生成拟合线坐标
    x_range = xlim;
    xlim
    x_fit = linspace(x_range(1), x_range(2), 100)';
    
    % 计算预测值和置信区间
    [y_fit, delta] = polyconf(p_fit, x_fit, S_fit, 'PredOpt', 'curve', 'SimOpt', 'on');
    
    % 绘制拟合线和阴影
    plot(x_fit, y_fit, 'Color', ColorLine, 'LineWidth', 2);
    fill([x_fit; flip(x_fit)], [y_fit - delta; flip(y_fit + delta)], Colorbound, ...
        'FaceAlpha', 0.2, 'EdgeColor', 'none');
    
    % 3. 统计指标处理
    valid_idx = ~isnan(X) & ~isnan(Y);
    [r, p_pearson] = corr(X(valid_idx), Y(valid_idx));
    
    % --- 核心修改：P 值与负号处理 ---
    
    % A. 确定显示的 P 值
    use_spin_p = false;
    if nargin > 7 && ~isempty(p_spin)
        p_show = p_spin;
        use_spin_p = true;
    else
        p_show = p_pearson;
    end
    
    % 处理 n_rot 默认值
    if nargin < 9 || isempty(n_rot)
        n_rot = 1000; % 默认 1000 次
    end
    
    % B. 格式化 r 值 (替换负号)
    r_str = sprintf('%.3f', r);
    r_str = strrep(r_str, '-', math_minus);
    
    % C. 格式化 p 值 (科学计数法 + 负号修正 + Spin处理)
    if use_spin_p && p_show == 0
        % 如果是 Spin Test 且 p=0，显示为 < 1/n_rot
        p_str = sprintf('< %.3f', 1/n_rot); % 例如 < 0.001
        p_label = 'p_{spin}';
    else
        % 常规 P 值格式化
        if p_show >= 0.0001
            p_str = sprintf('= %.3f', p_show);
        else
            exponent = floor(log10(p_show));
            mantissa = p_show / 10^exponent;
            p_str_sci = sprintf('%.1f \\times 10^{%d}', mantissa, exponent);
            % 替换科学计数法中的负号
            p_str = ['= ' strrep(p_str_sci, '-', math_minus)];
        end
        
        if use_spin_p
            p_label = 'p_{spin}';
        else
            p_label = 'p';
        end
    end
    
    % 4. 组合统计文本
    if nargin > 10 && ~isempty(custom_stats_text)
        stats_text = custom_stats_text;
    else
        % 格式: r = X.XX, p_spin = X.XX
        stats_text = sprintf('\\it{r} = %s, \\it{%s} %s', r_str, p_label, p_str);
    end
    
    % 5. 添加文本到图上 (右上角)
    text(0.90, 0.92, stats_text, ...
         'Units', 'normalized', ...
         'FontSize', 7, ... % 字体稍大一点点
         'HorizontalAlignment', 'right', ... % 改为右对齐，靠右显示更整洁
         'VerticalAlignment', 'bottom', ...
         'Interpreter', 'tex', ...
         'BackgroundColor', 'none'); % 透明背景

    % 6. 坐标轴美化
    ax = gca;
    ax.FontSize = 8;
    ax.FontName = 'Arial'; % Arial 对特殊字符支持较好
    ax.TickDir = 'out';
    ax.Box = 'off';
    ax.LineWidth = 0.85;

    hold off;
    grid off; axis square;
    set(gca, 'TickDir', 'out', 'LineWidth', 0.85, 'FontSize', 8);
    set(gca, 'TickLength', 4*[0.01 0.025]);

end