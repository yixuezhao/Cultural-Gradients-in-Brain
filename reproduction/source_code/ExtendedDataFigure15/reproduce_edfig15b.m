function reproduce_edfig15b
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
load(fullfile(package,'source_data','ExtendedDataFigure15','EDFig15b_joint_PCA.mat'));
set(groot,'defaultFigureVisible','off');
n_matched=size(score_joint_nations,1);
%% 1. Align & Flip Joint PC1 Axis for Visualization
% Flip Joint PC1 axis so China is oriented on the right (matching paper convention)
score_joint_provinces(:, 1) = -score_joint_provinces(:, 1);
score_joint_nations(:, 1)   = -score_joint_nations(:, 1);

% Vector projections in the joint space based on score correlations (matching ellipse axes)
corr_matrix(1, :)       = -corr_matrix(1, :);
corr_matrix_world(1, :) = -corr_matrix_world(1, :);
coeff_joint(:, 1)       = -coeff_joint(:, 1);

% Extract 2D projection vectors for Local and World PC1 & PC2
v_local_pc1 = [corr_matrix(1,1), corr_matrix(2,1)];
v_local_pc2 = [corr_matrix(1,2), corr_matrix(2,2)];
v_world_pc1 = [corr_matrix_world(1,1), corr_matrix_world(2,1)];
v_world_pc2 = [corr_matrix_world(1,2), corr_matrix_world(2,2)];

% Centroids
mu_china = mean(score_joint_provinces(:, 1:2), 1);
mu_world = mean(score_joint_nations(:, 1:2), 1);

scale = 2.4; % Vector display scale

%% 2. Generate Publication-Quality Figure
fig = figure('Position', [150, 150, 720, 480], 'Color', 'w');
ax = axes('Position', [0.12, 0.14, 0.54, 0.74]);
hold on;

% Draw 95% Confidence Ellipses (2 SD)
plot_ellipse(score_joint_provinces(:, 1:2), '#E18F81');
plot_ellipse(score_joint_nations(:, 1:2), '#8FAADC');

% Plot scatter points
s1 = scatter(score_joint_provinces(:,1), score_joint_provinces(:,2), 55, ...
    'MarkerFaceColor', '#E18F81', 'MarkerEdgeColor', 'w', 'LineWidth', 0.6); % China (pink/terracotta)
s2 = scatter(score_joint_nations(:,1), score_joint_nations(:,2), 55, ...
    'MarkerFaceColor', '#8FAADC', 'MarkerEdgeColor', 'w', 'LineWidth', 0.6); % Nations (soft blue)

% Plot PC axes starting from centroids
q1 = quiver(mu_china(1), mu_china(2), v_local_pc1(1)*scale, v_local_pc1(2)*scale, 0, ...
    'Color', '#D95319', 'LineWidth', 2.8, 'MaxHeadSize', 0.45);
q2 = quiver(mu_world(1), mu_world(2), v_world_pc1(1)*scale, v_world_pc1(2)*scale, 0, ...
    'Color', '#0072BD', 'LineWidth', 2.8, 'MaxHeadSize', 0.45);

q3 = quiver(mu_china(1), mu_china(2), v_local_pc2(1)*scale, v_local_pc2(2)*scale, 0, ...
    'Color', '#D95319', 'LineWidth', 2.8, 'MaxHeadSize', 0.45);
q4 = quiver(mu_world(1), mu_world(2), v_world_pc2(1)*scale, v_world_pc2(2)*scale, 0, ...
    'Color', '#0072BD', 'LineWidth', 2.8, 'MaxHeadSize', 0.45);

% Text Labels (carefully offset for clarity)
text(mu_china(1) + v_local_pc1(1)*scale + 0.15, mu_china(2) + v_local_pc1(2)*scale + 0.15, ...
    'Local PC1', 'Color', '#D95319', 'FontWeight', 'bold', 'FontSize', 9.5, 'HorizontalAlignment', 'left');
text(mu_world(1) + v_world_pc1(1)*scale - 0.15, mu_world(2) + v_world_pc1(2)*scale - 0.25, ...
    'World PC1', 'Color', '#0072BD', 'FontWeight', 'bold', 'FontSize', 9.5, 'HorizontalAlignment', 'center');
text(mu_china(1) + v_local_pc2(1)*scale - 0.2, mu_china(2) + v_local_pc2(2)*scale - 0.25, ...
    'Local PC2', 'Color', '#D95319', 'FontWeight', 'bold', 'FontSize', 9.5, 'HorizontalAlignment', 'right');
text(mu_world(1) + v_world_pc2(1)*scale + 0.15, mu_world(2) + v_world_pc2(2)*scale + 0.15, ...
    'World PC2', 'Color', '#0072BD', 'FontWeight', 'bold', 'FontSize', 9.5, 'HorizontalAlignment', 'left');

% Reference dashed axes
plot([-6 6], [0 0], 'k--', 'LineWidth', 0.5);
plot([0 0], [-6 6], 'k--', 'LineWidth', 0.5);

% Equal data aspect ratio and consistent tick scale
axis equal;
xlim([-5 5]);
ylim([-4 4]);
set(gca, 'XTick', -4:2:4, 'YTick', -4:2:4);

xlabel(sprintf('Joint PC1 (%.1f%%, flipped)', explained_joint(1)), 'FontSize', 10, 'FontWeight', 'bold');
ylabel(sprintf('Joint PC2 (%.1f%%)', explained_joint(2)), 'FontSize', 10, 'FontWeight', 'bold');
title(sprintf('PCA Subspace Geometry: China (30 Prov.) vs. World (%d Nations)', n_matched), ...
    'FontSize', 10.5, 'FontWeight', 'bold');

lgd = legend([s1, s2, q1, q2], ...
    {'China Provinces (N=30)', sprintf('World Nations (N=%d)', n_matched), 'China Local PC Axes', 'World PC Axes'}, ...
    'Position', [0.68, 0.62, 0.29, 0.25], 'Box', 'off', 'FontSize', 9);

% Formatting
ax = gca;
ax.XAxis.TickDirection = 'out';
ax.YAxis.TickDirection = 'out';
ax.FontName = 'Helvetica';
ax.XLabel.FontName = 'Helvetica';
ax.YLabel.FontName = 'Helvetica';
ax.LineWidth = 0.85;
ax.XLabel.FontSize = 10;
ax.YLabel.FontSize = 10;
ax.TickLength = [0.02, 0.025];
box off;


out=fullfile(package,'validation','reproduced','ExtendedDataFigure15');
if ~isfolder(out),mkdir(out);end
publication_export('savefig',fig,fullfile(out,'EDFig15b_joint_PCA_26nations.fig'));
publication_export('exportgraphics',fig,fullfile(out,'EDFig15b_joint_PCA_26nations.png'),'Resolution',250);
print(fig,fullfile(out,'EDFig15b_joint_PCA_26nations.svg'),'-dsvg','-painters');close(fig);
end
function plot_ellipse(data, color)
    mu = mean(data(:, 1:2), 1);
    Sigma = cov(data(:, 1:2));
    [V, D] = eig(Sigma);
    t = linspace(0, 2*pi, 100);
    circle = [cos(t); sin(t)];
    sd_scale = 2; % 2 SD ellipse (approx 95% coverage)
    ellipse = (V * sqrt(D) * sd_scale * circle)' + mu;
    plot(ellipse(:,1), ellipse(:,2), 'Color', color, 'LineWidth', 1.4, 'LineStyle', '-');
end

