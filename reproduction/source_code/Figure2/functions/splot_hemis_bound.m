function splot_hemis_bound(X, Y, ColorScatter, ColorEdge, ColorLine, Colorbound, lhidx, p_val, partial_r, ylim_range)
    % Debugging color parameters removed
    
    % Draw a scatter plot
    scatter(X(lhidx), Y(lhidx), 'MarkerFaceColor', ColorScatter{1}, 'MarkerEdgeColor', ColorEdge, ...
        'MarkerFaceAlpha', 1, 'SizeData', 15);
    hold on;
    scatter(X(~lhidx), Y(~lhidx), 'MarkerFaceColor', ColorScatter{2}, 'MarkerEdgeColor', ColorEdge, ...
        'MarkerFaceAlpha', 1, 'SizeData', 15);
    hold on;
    
    % Regression fit (with standard errors)
    [b, ~, stats] = glmfit(X(:), Y(:));
    x_range = xlim;
    x_fit = linspace(x_range(1), x_range(2), 100)';
    
    % Calculate fitted values ​​and confidence intervals
    y_fit = b(1) + b(2) * x_fit;
    se_b = stats.se;
    t_val = tinv(0.975, stats.dfe);
    ci_lower = b(1) + b(2) * x_fit - t_val * sqrt(se_b(1)^2 + (x_fit - mean(X)).^2 * se_b(2)^2);
    ci_upper = b(1) + b(2) * x_fit + t_val * sqrt(se_b(1)^2 + (x_fit - mean(X)).^2 * se_b(2)^2);
    
    % Plot regression line and confidence interval
    plot(x_fit, y_fit, 'Color', ColorLine, 'LineWidth', 1.5);
    hold on;
    % Make sure Colorbound is a valid RGB triplet
    fill([x_fit; flip(x_fit)], [ci_lower; flip(ci_upper)], Colorbound, ...
        'FaceAlpha', 0.2, 'EdgeColor', 'none');
    valid_idx = ~isnan(X) & ~isnan(Y);
    % Determine r value and label
    if nargin > 8 && ~isempty(partial_r)
        r = partial_r;
        r_label = '\it{partial \beta}';
    else
        r = corr(X(valid_idx), Y(valid_idx));
        r_label = '\it{r}';
    end
    % Calculate correlation coefficient
    if nargin > 7 && ~isempty(p_val)
        p = p_val;
    else
        [~,p] = corr(X(valid_idx), Y(valid_idx));
    end
    % Generate scientific notation format for p-values
    if p == 0
        pText = '\approx 0';
    elseif p >= 0.0001
        pText = sprintf(' = %.4f', p);
    elseif p < 0.0001
        pText = '< 0.0001';
    else
        exponent = floor(log10(p));
        mantissa = p / 10^exponent;
        pText = sprintf('%.1f \\times 10^{%d}', mantissa, exponent);
    end
    
    % Add r, p, n text to the upper center of the figure (just below the title)
    axes_range = axis; % Get the current coordinate axis range [xmin xmax ymin ymax]
    text(0.5, 0.98, ...
         sprintf('%s = %.3f, \\it{p}_{spin} %s', r_label, r, pText), 'Units','normalized', ...
         'FontSize', 8, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
         'Interpreter', 'tex');
    
    % Adjust axis style
    ax = gca;
    ax.FontSize = 10;
    ax.FontName = 'Helvetica';
    ax.TickDir = 'out';
    ax.Box = 'off';
    ax.LineWidth = 1.5;
    
    
    % Apply custom y-axis limits if provided
    if nargin > 9 && ~isempty(ylim_range)
        ylim(ylim_range);
    end
    
    hold off;
end
