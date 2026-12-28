function plot_fig2a
here=fileparts(mfilename('fullpath'));
addpath(fullfile(here,'functions'));
set(groot,'defaultFigureVisible','off');
close all;
load(fullfile(here,'..','..','source_data','Figure2','Fig2a_PCA_SourceData.mat'));
d = Fig2a_Data;
d.score(:,2)=-d.score(:,2);
d.coeff(:,2)=-d.coeff(:,2);

%% ========================================================================
% Panel 1: PCA Biplot (Provinces and Culture Loadings)
% =========================================================================
figure('Color', 'white', 'Position', [100 200 900 600], 'Name', 'PCA Biplot');

% 1. Draw Province Scores (Scatter)
scatter(d.score(:,1), d.score(:,2), 30, 'filled', ...
    'MarkerFaceColor', hex2rgb('#71819E'), 'MarkerEdgeColor', 'none'); 
hold on;

% Add Province Labels
text(d.score(:,1) + 0.1, d.score(:,2), d.prov_use, ...
    'FontSize', 5, 'Color', [0.5 0.5 0.5], 'Interpreter', 'none');

% 2. Draw Culture Variable Loadings (Arrows/Lines)
% Calculate Scaling Factor to make arrows visually fit the scatter plot
max_score = max(abs(d.score(:)));
max_coeff = max(abs(d.coeff(:)));
scaleFactor = (max_score / max_coeff) * 0.7; 

for i = 1:size(d.coeff, 1)
    x_v = d.coeff(i,1) * scaleFactor;
    y_v = d.coeff(i,2) * scaleFactor;
    
    % Draw Line from origin
    line([0 x_v], [0 y_v], 'Color', hex2rgb('#B88076'), 'LineWidth', 0.85); 
    
    % Draw Text Label
    text(x_v * 1.1, y_v * 1.1, d.var_labels_short{i}, ...
        'Color', hex2rgb('#AB4D3E'), 'FontSize', 8, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center');
end

% 3. Beautify Biplot Axes
xlabel(sprintf('PC1 (%.2f%%)', d.explained(1)), 'FontSize', 8);
ylabel(sprintf('PC2 (%.2f%%)', d.explained(2)), 'FontSize', 8);
title('\fontsize{11}\rm PCA Biplot: provinces and culture loadings');

axis equal; grid off;
xlim([-4 7]);ylim([-4 3]);
set(gca, 'TickDir', 'out', 'LineWidth', 0.85, 'FontSize', 8, 'TickLength', 4*[0.01 0.025]);

% Add Cross Reference Lines (x=0, y=0)
x_lim = xlim; y_lim = ylim;
plot(x_lim, [0 0], 'k--', 'LineWidth', 0.85, 'Color', [0.4 0.4 0.4]);
plot([0 0], y_lim, 'k--', 'LineWidth', 0.85, 'Color', [0.4 0.4 0.4]);
hold off;

%% ========================================================================
% Panel 2: Scree Plot (Variance Explained)
% =========================================================================
figure('Color', 'white', 'Position', 0.8*[100 200 550 300], 'Name', 'Scree Plot');

% 1. Left Axis: Individual Variance (Bar)
yyaxis left
bar_handle = bar(d.explained);
bar_handle.FaceColor = hex2rgb('#B3C1D9');
bar_handle.EdgeColor = 'none';
ylabel('Variance (%)');
xlabel('PCs');
set(gca, 'YColor', 'k');

% Add Text Values on Top of Bars
text(1:length(d.explained), d.explained, num2str(d.explained, '%.1f%%'), ...
    'vert', 'bottom', 'horiz', 'center', 'FontSize', 8);

% 2. Right Axis: Cumulative Variance (Line)
yyaxis right
plot(cumsum(d.explained), '-o', 'LineWidth', 0.85, 'Color', hex2rgb('#B88076'), ...
    'MarkerFaceColor', 'w', 'MarkerSize', 4);
ylabel('Cumulative Variance (%)');
ylim([0 110]);
set(gca, 'YColor', hex2rgb('#AB4D3E')); % Deep red for right axis

% 3. Beautify Scree Plot Axes
title('\fontsize{11}\rm Variance explained across provinces');
box off;
set(gca, 'TickDir', 'out', 'LineWidth', 0.85, 'FontSize', 8, 'TickLength', 4*[0.01 0.025]);


%% ========================================================================
% Helper Function
% =========================================================================

out=fullfile(here,'..','..','validation','reproduced','Figure2');if ~exist(out,'dir'),mkdir(out);end
figs=findall(groot,'Type','figure');
for ii=1:numel(figs)
 publication_export('exportgraphics',figs(ii),fullfile(out,sprintf('plot_fig2a_%d.png',ii)),'Resolution',180);
 publication_export('savefig',figs(ii),fullfile(out,sprintf('plot_fig2a_%d.fig',ii)));
end
close all;
end
