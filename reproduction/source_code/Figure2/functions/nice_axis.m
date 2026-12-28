function nice_axis(ax, num_ticks)
    % nice_axis: 自动优化坐标轴范围和刻度
    % ax: 坐标轴句柄 (默认 gca)
    % num_ticks: 期望的刻度数量 (默认 5-8 之间自动调整)
    
    if nargin < 2, num_ticks = 6; end % 稍微增加默认 ticks，让步长更细腻
    if nargin < 1, ax = gca; end
    
    axis_str = {'X', 'Y'};
    
    % 定义“漂亮”的步长基数
    nice_bases = [1, 2, 2.5, 5, 10];
    
    for i = 1:2
        xy = axis_str{i};
        lim_name = [xy 'Lim'];
        tick_name = [xy 'Tick'];
        
        raw_lim = get(ax, lim_name);
        % 处理常数直线或极小范围的情况
        if abs(raw_lim(2) - raw_lim(1)) < 1e-10
            raw_lim = [raw_lim(1)-0.5, raw_lim(1)+0.5]; 
        end
        
        range_val = raw_lim(2) - raw_lim(1);
        
        % 1. 初步计算理想步长
        raw_step = range_val / (num_ticks - 1);
        mag = 10^floor(log10(raw_step));
        norm_step = raw_step / mag;
        
        % 2. 向上匹配最近的漂亮步长
        % find 第一个比 norm_step 大的基数
        idx = find(nice_bases >= norm_step, 1);
        if isempty(idx)
            base_s = 10;
        else
            base_s = nice_bases(idx);
        end
        final_step = base_s * mag;
        
        % ==========================================================
        % 【核心改进】 回缩检查 (Padding Check)
        % ==========================================================
        % 计算按当前步长扩展后的范围
        test_min = floor(raw_lim(1) / final_step) * final_step;
        test_max = ceil(raw_lim(2) / final_step) * final_step;
        new_range = test_max - test_min;
        
        % 如果新范围比原始数据范围大太多 (例如 > 1.4倍)，
        % 且缩小步长后刻度数量不会爆炸 (例如 < 2.5倍 num_ticks)，
        % 则强制降低一档步长。
        max_padding_ratio = 1.40; 
        
        if (new_range / range_val) > max_padding_ratio
            % 尝试降档
            if idx > 1
                base_s_smaller = nice_bases(idx-1);
                new_mag = mag;
            else
                % 如果当前是 1，则降档到上一级数量级的 5 (即 0.5)
                base_s_smaller = 5;
                new_mag = mag / 10;
            end
            
            smaller_step = base_s_smaller * new_mag;
            
            % 检查降档后的刻度数量是否还能接受 (防止变成几十个刻度)
            approx_ticks = range_val / smaller_step;
            if approx_ticks <= num_ticks * 2.5
                final_step = smaller_step; % 采纳更小的步长
            end
        end
        % ==========================================================
        
        % 3. 应用最终步长
        new_min = floor(raw_lim(1) / final_step) * final_step;
        new_max = ceil(raw_lim(2) / final_step) * final_step;
        
        % 再次防止浮点数精度问题导致的显示不全
        if new_max < raw_lim(2), new_max = new_max + final_step; end
        if new_min > raw_lim(1), new_min = new_min - final_step; end
        
        set(ax, lim_name, [new_min, new_max], ...
                tick_name, new_min:final_step:new_max);
    end
    
    set(ax, 'TickDir', 'out', 'LineWidth', 0.85, 'FontSize', 8, 'TickLength', 4*[0.01 0.025]);
end