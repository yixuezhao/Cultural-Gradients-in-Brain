function plot_fig2cd_pc1
here=fileparts(mfilename('fullpath'));
addpath(fullfile(here,'functions'));
set(groot,'defaultFigureVisible','off');
close all;
load(fullfile(here,'..','..','source_data','Figure2','Fig2_PC1_SourceData.mat'));

sorted_p_values_spin=permutation_p_absolute(sorted_null_betas_spin,sorted_real_betas_spin);
spin_p_eigen=sorted_p_values_spin(strcmpi(string(sorted_map_names_spin),'eigenmode2'));assert(isscalar(spin_p_eigen));
sorted_p_values_shuf=permutation_p_absolute(sorted_null_betas_shuf,sorted_real_betas_shuf);
[matched,spin_order]=ismember(lower(string(sorted_map_names_shuf)),lower(string(sorted_map_names_spin)));
assert(all(matched),'Spin and province tests must use the same reference labels.');
% A significant marker requires both tests to pass.
spin_p_aligned=sorted_p_values_spin(spin_order);
joint_p=max(sorted_p_values_shuf(:),spin_p_aligned(:));
% Define color parameters
ColorScatter = {'#F5CBE5', '#BDE5DE'}; % pink for lh, green for rh
ColorLine = '#9970AB'; % Green regression line
Colorbound = [153,112,171]/255; % Gray confidence interval
color_violin = hex2rgb('D9E3F3'); % Light blue
color_real_val = [0.8500 0.3250 0.0980]; % Orange

%% ========================================================================
% Figure 2d: Province Permutation Ridge Regression Violin Plot
% =========================================================================
fig_d = figure('Name', 'PC1_Violin_Plots', 'Position', 0.9*[100  100  450  250], 'Color', 'white');
ax_d = gca;
hold(ax_d, 'on');
sign_real_shuf = 2*(sorted_real_betas_shuf>=0)-1; 

for bpp = 1:n_maps
    y_position = n_maps - bpp + 1; 
    plotHorizontalViolinCorr(ax_d, ...
        sign_real_shuf(bpp)*sorted_null_betas_shuf(:, bpp), ...  
        sign_real_shuf(bpp)*sorted_real_betas_shuf(bpp), ...     
        joint_p(bpp), ...       
        y_position, ...                 
        color_violin);                
end

% Beautify axes
ax_d.FontSize = 10;
ax_d.LineWidth = 0.85;
box(ax_d, 'off');
yticks(1:n_maps);
yticklabels(flipud(sorted_map_names_shuf(:))); 
ylim([0.5, n_maps + 0.5]);
ax_d.YDir = 'normal'; 
xlabel(sprintf('Coefficient (k=%.2f, for CulturePC%d)', k_ridge, ccc), 'FontSize', 11);

max_val_shuf = max(abs([sorted_real_betas_shuf; sorted_null_betas_shuf(:)]));
xlim_max_shuf = max_val_shuf * 1.1; 
if xlim_max_shuf < 0.01, xlim_max_shuf = 0.01; end
xline(0, 'k--', 'LineWidth', 0.85);
title(sprintf('Multivariate regression\n (predicting culture PC%d)', ccc), 'FontSize', 11);
set(ax_d, 'TickDir', 'out', 'LineWidth', 0.85, 'FontSize', 8, 'TickLength', 4*[0.01 0.025]);
xlim([-1 1]); 


%% ========================================================================
% Figure 2e: Scatter eigenmode2 with Culture PC1
% =========================================================================
fig_e1 = figure('Name', 'PC1_Scatter_Hist', 'Color', 'white', 'Position', [100 200 1000 420]);

% Subplot 1: Scatter
subplot(1, 2, 1);
splot_hemis_bound(brainmap_eigen, CulturePC1, ColorScatter, 'none', ColorLine, Colorbound, lhidx, spin_p_eigen, real_val_eigen);
add_beta_ci(here,1,real_val_eigen);
title(['\fontsize{11}\rm' sprintf('Culture PC%d effect',ccc)], 'FontSize', 11);
xlabel('Eigenmode 2')
ylabel(sprintf('Culture PC%d coefficients\n',ccc));
axis square;

% Subplot 2: Permutation validation
subplot(1, 2, 2); hold on;
plot_perm_validation(tpR_eigen, real_val_eigen, 'Province shuffling', 'Partial beta with Eigenmode 2');
xlim([-1 1]);

out=fullfile(here,'..','..','validation','reproduced','Figure2');if ~exist(out,'dir'),mkdir(out);end
figs=findall(groot,'Type','figure');
for ii=1:numel(figs)
 publication_export('exportgraphics',figs(ii),fullfile(out,sprintf('plot_fig2cd_pc1_%d.png',ii)),'Resolution',180);
 publication_export('savefig',figs(ii),fullfile(out,sprintf('plot_fig2cd_pc1_%d.fig',ii)));
end
close all;
end

