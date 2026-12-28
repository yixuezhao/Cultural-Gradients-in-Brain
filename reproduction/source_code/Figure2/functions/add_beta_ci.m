function add_beta_ci(here,pc,observed)
d=load(fullfile(here,'..','..','source_data','Figure2',sprintf('Fig2_PC%d_beta_CI.mat',pc)));
assert(abs(d.beta-observed)<1e-9);
text(.5,.90,sprintf('95%% CI [%.3f, %.3f]',d.CI95(1),d.CI95(2)), ...
 'Units','normalized','FontSize',8,'HorizontalAlignment','center','VerticalAlignment','top');
end
