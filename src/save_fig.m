function save_fig(fig, name, p)
%SAVE_FIG Save a figure as PNG under figures/ (public) or figures/team/ (private).
%   save_fig(fig, name)      -> figures/<name>.png
%   save_fig(fig, name, p)   -> figures/team/<name>.png when p.mode is 'team'
%   save_fig(fig, name, 'team') forces the private folder (measured-data figures).
root = fileparts(fileparts(mfilename('fullpath')));
folder = fullfile(root, 'figures');
private = false;
if nargin >= 3
    if ischar(p) || isstring(p), private = strcmp(p, 'team');
    else, private = isfield(p, 'mode') && strcmp(p.mode, 'team'); end
end
if private, folder = fullfile(folder, 'team'); end
if ~exist(folder, 'dir'), mkdir(folder); end
exportgraphics(fig, fullfile(folder, [name '.png']), 'Resolution', 150);
end
