function plot_fig2cd_pc2
here=fileparts(mfilename('fullpath'));
addpath(fullfile(here,'functions'));
set(groot,'defaultFigureVisible','off');
close all;
load(fullfile(here,'..','..','source_data','Figure2','Fig2_PC2_SourceData.mat'));

sorted_p_values_spin=permutation_p_absolute(sorted_null_betas_spin,sorted_real_betas_spin);
spin_p_scatter=sorted_p_values_spin(strcmpi(string(sorted_map_names_spin),'SAaxis'));assert(isscalar(spin_p_scatter));
sorted_p_values_shuf=permutation_p_absolute(sorted_null_betas_shuf,sorted_real_betas_shuf);
% Define color parameters
ColorScatter = {'#F5CBE5', '#BDE5DE'}; % pink for lh, green for rh
ColorLine = '#9970AB'; % Green regression line
Colorbound = [153,112,171]/255; % Gray confidence interval
color_violin = hex2rgb('D9E3F3'); % Light blue
color_real_val = [0.8500 0.3250 0.0980]; % Orange

%% ========================================================================
% Figure 2d: Province Permutation Violin Plot (PC2)
% =========================================================================
fig_d = figure('Name', 'PC2_Violin_Plots', 'Position', 0.9*[100  100  450  250], 'Color', 'white');
ax_d = gca;
hold(ax_d, 'on');
sign_real_shuf = 2*(sorted_real_betas_shuf>=0)-1; 

for bpp = 1:n_maps_shuf
    y_position = n_maps_shuf - bpp + 1; 
    plotHorizontalViolinCorr(ax_d, ...
        sign_real_shuf(bpp)*sorted_null_betas_shuf(:, bpp), ...  
        sign_real_shuf(bpp)*sorted_real_betas_shuf(bpp), ...     
        sorted_p_values_shuf(bpp), ...       
        y_position, ...                 
        color_violin);                
end

% Beautify axes
ax_d.FontSize = 10;
ax_d.LineWidth = 0.85;
box(ax_d, 'off');
yticks(1:n_maps_shuf);
yticklabels(flipud(sorted_map_names_shuf(:))); 
ylim([0.5, n_maps_shuf + 0.5]);
ax_d.YDir = 'normal'; 
xlabel('Coefficient', 'FontSize', 11); % User code had 'Coefficient' instead of Ridge

max_val_shuf = max(abs([sorted_real_betas_shuf; sorted_null_betas_shuf(:)]));
xlim_max_shuf = max_val_shuf * 1.1; 
if xlim_max_shuf < 0.01, xlim_max_shuf = 0.01; end
xline(0, 'k--', 'LineWidth', 0.85);
title(sprintf('Multivariate regression\n (predicting culture PC%d)', ccc), 'FontSize', 11);
set(ax_d, 'TickDir', 'out', 'LineWidth', 0.85, 'FontSize', 8, 'TickLength', 4*[0.01 0.025]);
xlim([-1 1]); 


%% ========================================================================
% Figure 2e: Scatter SAaxis with (-Culture PC2)
% =========================================================================
fig_e = figure('Name', 'PC2_Scatter_Hist', 'Color', 'white', 'Position', [100 200 1000 420]);

% Subplot 1: Scatter
subplot(1, 2, 1);
splot_hemis_bound(brainmap_scatter, tf_scatter, ColorScatter, 'none', ColorLine, Colorbound, lhidx, spin_p_scatter, real_val_scatter);
add_beta_ci(here,2,real_val_scatter);
title(['\fontsize{11}\rm' sprintf('Culture PC%d effect',ccc)], 'FontSize', 11);
xlabel('S-A Axis');
ylabel(sprintf('Culture PC%d coefficients\n',ccc));
axis square;

% Subplot 2: Permutation validation
subplot(1, 2, 2); hold on;
plot_perm_validation(tpR_scatter, real_val_scatter, 'Province shuffling', 'Partial beta with S-A axis');
xlim([-1 1]);
out=fullfile(here,'..','..','validation','reproduced','Figure2');if ~exist(out,'dir'),mkdir(out);end
figs=findall(groot,'Type','figure');
for ii=1:numel(figs)
 publication_export('exportgraphics',figs(ii),fullfile(out,sprintf('plot_fig2cd_pc2_%d.png',ii)),'Resolution',180);
 publication_export('savefig',figs(ii),fullfile(out,sprintf('plot_fig2cd_pc2_%d.fig',ii)));
end
close all;
end

