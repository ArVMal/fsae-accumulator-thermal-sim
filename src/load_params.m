function p = load_params(mode)
%LOAD_PARAMS Return the parameter struct. mode = 'public' (default) or 'team'.
if nargin < 1, mode = 'public'; end
switch mode
    case 'public'
        p = params_public();
    case 'team'
        assert(exist('params_team','file')==2, ...
            'params_team.m not found. Copy params_team_TEMPLATE.m to params_team.m.');
        p = params_team();
    otherwise
        error('Unknown mode "%s". Use "public" or "team".', mode);
end
p.mode = mode;
end
