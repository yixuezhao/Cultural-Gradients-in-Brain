function plot_fig3b_efg(source_file,out)
% This native renderer recalculates B from the saved shuffles. Both B insets use these archived permutations; see Fig3_inference.md.
here=fileparts(mfilename('fullpath'));addpath(fullfile(here,'..','Figure2','functions'));addpath(fullfile(here,'functions'));set(groot,'defaultFigureVisible','off');close all;
if nargin<1,source_file=fullfile(here,'..','..','source_data','Figure3','Fig3_ExtFig9_SourceData.mat');end
if nargin<2,out=fullfile(here,'..','..','validation','reproduced','Figure3');end
load(source_file);
spin_source=load(fullfile(fileparts(source_file),'Fig3_scatter_spin.mat'));
mechanism_source=load(fullfile(fileparts(source_file),'Fig3_mechanism_spin.mat'));
% Assuming generic templates are loaded here if needed for brain maps
% load('generic_surface_templates.mat', 'surface_500_L_inf', 'surface_500_R_inf');

ColorScatter = {'#F5CBE5', '#BDE5DE'}; % Pink for LH, Green for RH
ColorLine    = '#9970AB';              % Purple regression line
Colorbound   = [153,112,171]/255;      % Purple confidence interval

for ccc = 1:2
    data = ExtFig9_Data(ccc);
    pc_name = sprintf('PC%d', ccc);

    %% ====================================================================
    % 1. GLM Effects Scatter & Province Permutations
    % =====================================================================
    % 1A. Adaptation Effect
    figure('Name', sprintf('%s_Adaptation_Scatter', pc_name), 'Color', 'w', 'Position', [100, 250, 0.8*0.9*650, 0.8*0.9*300]);
    subplot(1, 2, 1);
    splot_hemis_bound(data.beta_org, data.beta_adp, ColorScatter, 'none', ColorLine, Colorbound, lhidx, permutation_p_absolute(spin_source.(sprintf('pc%d_adp',ccc)).spin_null,data.r_adp),numel(spin_source.(sprintf('pc%d_adp',ccc)).spin_null));
    title(sprintf('Adaptation effect (%s)', pc_name), 'FontSize', 11);
    xlabel('Origin Beta'); ylabel('Acculturation Beta'); axis square; nice_axis(gca);
    subplot(1, 2, 2); hold on;
    plot_province_permutation(data.nullprv_r_adp, data.r_adp, 'Correlation (Origin vs Acculturation)');

    % 1B. Modulation (Interaction) Effect
    figure('Name', sprintf('%s_Modulation_Scatter', pc_name), 'Color', 'w', 'Position', [100, 250, 0.8*0.9*650, 0.8*0.9*300]);
    subplot(1, 2, 1);
    splot_hemis_bound(data.beta_org, data.beta_int, ColorScatter, 'none', ColorLine, Colorbound, lhidx, permutation_p_absolute(spin_source.(sprintf('pc%d_int',ccc)).spin_null,data.r_int),numel(spin_source.(sprintf('pc%d_int',ccc)).spin_null));
    title(sprintf('Modulation Effect (%s)', pc_name), 'FontSize', 11);
    xlabel('Origin Beta'); ylabel('Interaction Beta'); axis square; nice_axis(gca);
    subplot(1, 2, 2); hold on;
    plot_province_permutation(data.nullprv_r_int, data.r_int, 'Correlation (Origin vs Interaction)');

    % 1C. Disruption (Migration) Effect
    figure('Name', sprintf('%s_Disruption_Scatter', pc_name), 'Color', 'w', 'Position', [100, 250, 0.8*0.9*650, 0.8*0.9*300]);
    subplot(1, 2, 1);
    splot_hemis_bound(data.beta_org, data.beta_imm, ColorScatter, 'none', ColorLine, Colorbound, lhidx, permutation_p_absolute(spin_source.(sprintf('pc%d_imm',ccc)).spin_null,data.r_imm),numel(spin_source.(sprintf('pc%d_imm',ccc)).spin_null));
    title(sprintf('Disruption Effect (%s)', pc_name), 'FontSize', 11);
    xlabel('Origin Beta'); ylabel('Migration Beta'); axis square; nice_axis(gca);
    subplot(1, 2, 2); hold on;
    plot_province_permutation(data.nullprv_r_imm, data.r_imm, 'Correlation (Origin vs Migration)');

    %% ====================================================================
    % 2. Stayers vs Movers Contrast
    % =====================================================================
    figure('Name', sprintf('%s_Stayers_Movers', pc_name), 'Color', 'w', 'Position', [100, 250, 385, 170]);
    subplot(1,2,1); hold on;

    x = data.brainmap_global;
    y1 = data.beta_stay;
    y2 = data.beta_move;

    color_1_hex = colorpair{1,3}; rgb_1 = hex2rgb(colorpair{1,2}); line_1 = rgb_1*0.8;
    color_2_hex = colorpair{2,3}; rgb_2 = hex2rgb(colorpair{2,2}); line_2 = rgb_2*0.8;

    x_range = linspace(-0.1*0.8, 0.1*0.8, 100);

    % Plot Movers (Group 2)
    [p_fit, S_fit] = polyfit(x, y2, 1);
    [y_fit, delta] = polyconf(p_fit, x_range, S_fit, 'PredOpt', 'curve', 'SimOpt', 'on');
    fill([x_range, fliplr(x_range)], [y_fit - delta, fliplr(y_fit + delta)], rgb_2, 'FaceAlpha', 0.3, 'EdgeColor', 'none');
    h2 = scatter(x, y2, 10, 'filled', 'MarkerFaceColor', rgb_2, 'DisplayName', sprintf('Different provinces (r = %.3f)', data.r_move));
    plot(x_range, y_fit, 'Color', line_2, 'LineWidth', 0.85);

    % Plot Stayers (Group 1)
    [p_fit, S_fit] = polyfit(x, y1, 1);
    [y_fit, delta] = polyconf(p_fit, x_range, S_fit, 'PredOpt', 'curve', 'SimOpt', 'on');
    fill([x_range, fliplr(x_range)], [y_fit - delta, fliplr(y_fit + delta)], rgb_1, 'FaceAlpha', 0.4, 'EdgeColor', 'none');
    h1 = scatter(x, y1, 10, 'filled', 'MarkerFaceColor', rgb_1, 'DisplayName', sprintf('Same province (r = %.3f)', data.r_stay));
    plot(x_range, y_fit, 'Color', line_1, 'LineWidth', 0.85);

    p_perm = min(1, 2 * min(mean(data.null_dist_move <= data.z_diff_move), mean(data.null_dist_move >= data.z_diff_move)));
    p_str = sprintf('p_{perm} = %.4f', p_perm);
    if p_perm < 0.001, p_str = 'p_{perm} < 0.001'; end
    z_str = strrep(sprintf('\\DeltaZ = %.3f', data.z_diff_move), '-', char(8722));
    text(0.05, 0.05, ['\fontsize{9} \rm' sprintf('%s, %s', z_str, p_str)],'Units','normalized');
    legend([h1, h2], 'Location', 'northwest', 'Box', 'off', 'FontSize', 8);

    set(gca, 'XLim', [-0.1 0.1], 'XTick', -0.1:0.05:0.1, 'YLim', [-0.2 0.2], 'YTick', -0.2:0.05:0.2, 'TickDir', 'out', 'Box', 'off');
    axis square; nice_axis(gca);

    % Permutation Plot
    subplot(1,2,2);
    plot_perm_validation(data.null_dist_move, data.z_diff_move, '', '', 0, p_perm);
    set(gca, 'YColor', 'none');

    %% ====================================================================
    % 3. Mechanism Separation (Movers Only)
    % =====================================================================
    figure('Name', sprintf('%s_Acculturation_Effect', pc_name), 'Color', 'w', 'Position', [100, 250, 0.8*0.8*650, 0.8*0.8*300]);
    subplot(1, 2, 1);
    splot_hemis_bound(data.ref_culture_gradients, data.beta_switch, ColorScatter, 'none', ColorLine, Colorbound, lhidx, permutation_p_absolute(mechanism_source.(sprintf('pc%d_mech',ccc)).spin_null,mechanism_source.(sprintf('pc%d_mech',ccc)).observed),numel(mechanism_source.(sprintf('pc%d_mech',ccc)).spin_null));
    title('Acculturation Effect', 'FontSize', 11, 'FontWeight', 'bold');
    xlabel('Original Culture Effect', 'FontSize', 8); ylabel('Cultural Acculturation Effect', 'FontSize', 8); axis square;

    subplot(1, 2, 2);
    plot_perm_validation(data.null_r_adp_mech, data.real_r_adp_mech, 'Adaptation Effect Validation', 'correlation (Origin vs. Acculturation)');

    %% ====================================================================
    % 4. Brain Maps Plotting ('adp', 'int', 'imm' effects)
    % Note: Requires surface_500_L_inf and surface_500_R_inf in workspace
    % =====================================================================
    if false
        clim_t = [-5 5];
        medial_wall_L = find(surface_500_L_inf.label==0);
        medial_wall_R = find(surface_500_R_inf.label==0);
        
        effect_names = {'adp', 'int', 'imm'};
        effect_titles = {'Adaptation', 'Interaction', 'Migration'};
        
        disp(sprintf('Starting high-resolution 3D Brain Map rendering for %s (This may take a few minutes)...', pc_name));
        
        for eee = 1:length(effect_names)
            eff = effect_names{eee};
            eff_title = effect_titles{eee};
            
            disp(sprintf('  -> Rendering %s T-Map (Left Hemisphere)...', eff_title));
            % Left Hemisphere Map
            T_map = data.([eff '_T_map']);
            Rvalue_L = T_map(1:152);
            Rvalue_L = [nan; Rvalue_L(1:7); nan; Rvalue_L(8:end)];
            plt_L = Rvalue_L(surface_500_L_inf.label + 1);
            fig_L = draw_surface_bluewhitered_dull_nan(surface_500_L_inf, plt_L, 'lh', medial_wall_L, 1, clim_t);
            set(fig_L, 'Name', sprintf('%s_%s_T-Map_LH', pc_name, eff_title));
            title(sprintf('%s T-Map LH (%s)', eff_title, pc_name));
            
            disp(sprintf('  -> Rendering %s T-Map (Right Hemisphere)...', eff_title));
            % Right Hemisphere Map
            Rvalue_R = T_map(153:end);
            Rvalue_R = [nan; Rvalue_R(1:7); nan; Rvalue_R(8:end)];
            plt_R = Rvalue_R(surface_500_R_inf.label + 1);
            fig_R = draw_surface_bluewhitered_dull_nan(surface_500_R_inf, plt_R, 'rh', medial_wall_R, 1, clim_t);
            set(fig_R, 'Name', sprintf('%s_%s_T-Map_RH', pc_name, eff_title));
            title(sprintf('%s T-Map RH (%s)', eff_title, pc_name));
        end
    else
        disp('Notice: Brain maps skipped because surface templates are not loaded.');
    end
end
if ~exist(out,'dir'),mkdir(out);end
figs=findall(groot,'Type','figure');
for j=1:numel(figs)
 set(figs(j),'Position',[100 100 1050 650]);
 name=regexprep(get(figs(j),'Name'),'[^a-zA-Z0-9_]','_');if isempty(name),name=sprintf('panel%d',j);end
 publication_export('exportgraphics',figs(j),fullfile(out,['plot_fig3b_efg_' name '.png']),'Resolution',150);
 publication_export('savefig',figs(j),fullfile(out,['plot_fig3b_efg_' name '.fig']));
end
close all;disp('plot_fig3b_efg DONE');
end

function plot_province_permutation(draws, observed, axis_label)
left = mean(draws(:) <= observed);
right = mean(draws(:) >= observed);
p = min(1, 2 * min(left, right));
plot_perm_validation(draws, observed, 'Permutation, province level', axis_label, 0, p);
end
