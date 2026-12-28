function plot_edfig1f(source_file,out)
% Plot existing ICC arrays with the original public script's color limits.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
data_dir=fullfile(root,'source_data','ExtendedDataFigure1');
if nargin<1,source_file=fullfile(data_dir,'ExtFig1_ICC_SourceData.mat');end
if nargin<2,out=fullfile(root,'validation','reproduced');end
if ~exist(out,'dir'),mkdir(out);end
addpath(fullfile(fileparts(mfilename('fullpath')),'functions'));
D=load(source_file);
L=load(fullfile(data_dir,'surfaces','surface_500_L_inflated.mat'));
R=load(fullfile(data_dir,'surfaces','surface_500_R_inflated.mat'));
surfaces={L.surface_500_L_inf,R.surface_500_R_inf};
modalities={'thickness','area','volume'};metrics={'icc1','icc3'};
for m=1:3
    for k=1:2
        values=D.ExtFig1_ICC_Data.(modalities{m}).(metrics{k});
        values=max(values(:),0);
        for h=1:2
            surf=surfaces{h};hemisphere='lh';idx=1:152;
            if h==2,hemisphere='rh';idx=153:308;end
            v=values(idx);v=[nan;v(1:7);nan;v(8:end)];
            mapped=v(surf.label+1);limits=[-.01 .01];if k==2,limits=[-1 1];end
            fig=draw_surface_bluewhitered_dull_nan(surf,mapped,hemisphere,find(surf.label==0),1,limits);
            set(fig,'Color','w','Visible','off');
            publication_export('exportgraphics',fig,fullfile(out,sprintf('EDFig1f_%s_%s_%s.png',modalities{m},metrics{k},hemisphere)),'Resolution',200);
            publication_export('savefig',fig,fullfile(out,sprintf('EDFig1f_%s_%s_%s.fig',modalities{m},metrics{k},hemisphere)));
            close(fig);
        end
    end
end
end
