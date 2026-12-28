function publication_export(kind,target,varargin)
root=fileparts(mfilename('fullpath'));
while ~isfile(fullfile(root,'publication_style.m'))
 parent=fileparts(root);assert(~strcmp(parent,root),'Cannot find publication_style.m');root=parent;
end
addpath(root);
fig=target;if ~strcmp(get(target(1),'Type'),'figure'),fig=ancestor(target,'figure');end
publication_style(fig);
switch kind
 case 'savefig',savefig(target,varargin{:});
 case 'exportgraphics',exportgraphics(target,varargin{:});
end
end
