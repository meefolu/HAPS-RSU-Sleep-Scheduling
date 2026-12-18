function st = ieee_style(layout, visible)
%IEEE_STYLE  Publication-ready IEEE Transactions figure styling and export.
%   Decouples all figures from dark MATLAB desktop themes (light theme,
%   white canvas, pure black axes/labels/legends, editable .fig + vector
%   PDF/EPS + 600 dpi PNG).

    if nargin < 1 || isempty(layout),  layout  = 'single'; end
    if nargin < 2 || isempty(visible), visible = false;    end

    if islogical(visible) || isnumeric(visible)
        if visible, visible = 'on'; else, visible = 'off'; end
    end

    switch lower(layout)
        case 'single',      st.width_in = 3.50; st.height_in = 2.60;
        case 'double',      st.width_in = 7.16; st.height_in = 2.50;
        case 'double_tall', st.width_in = 7.16; st.height_in = 4.50;
        otherwise, error('ieee_style:layout', 'Use single, double, or double_tall.');
    end

    st.font_name   = 'Times New Roman';
    st.font_size   = 8.5;
    st.label_size  = 9.0;
    st.legend_size = 7.5;
    st.line_width  = 1.25;
    st.marker_size = 3.8;

    % Colourblind-safe Okabe-Ito palette (8 colours)
    st.colors = [ ...
        0.000, 0.447, 0.698; ... % 1: Blue
        0.835, 0.369, 0.000; ... % 2: Vermilion
        0.000, 0.620, 0.451; ... % 3: Bluish green
        0.800, 0.475, 0.655; ... % 4: Reddish purple
        0.902, 0.624, 0.000; ... % 5: Orange
        0.337, 0.706, 0.914; ... % 6: Sky blue
        0.941, 0.894, 0.259; ... % 7: Yellow
        0.000, 0.000, 0.000];    % 8: Black

    st.styles  = {'-', '--', '-.', ':', '-', '--'};
    st.markers = {'o', 's', '^', 'd', 'v', '*'};

    st.make_fig       = @(varargin) make_light_fig(st, visible, varargin{:});
    st.apply_axes     = @(ax) style_light_axes(ax, st);
    st.style_legend   = @(lgd) style_light_legend(lgd, st);
    st.style_colorbar = @(cb, lbl) style_light_colorbar(cb, lbl, st);
    st.export         = @(fig, base_path) export_ieee(fig, base_path);
end

function fig = make_light_fig(st, visible, varargin)
    h_in = st.height_in;
    if ~isempty(varargin) && ~isempty(varargin{1})
        h_in = varargin{1};
    end

    fig = figure('Units', 'inches', ...
                 'Position', [1.0, 1.0, st.width_in, h_in], ...
                 'Color', [1 1 1], ...
                 'PaperPositionMode', 'auto', ...
                 'Visible', visible);
    try, set(fig, 'Theme', 'light'); catch, end

    set(fig, ...
        'DefaultAxesFontName',             st.font_name, ...
        'DefaultTextFontName',             st.font_name, ...
        'DefaultAxesFontSize',             st.font_size, ...
        'DefaultTextFontSize',             st.label_size, ...
        'DefaultLegendFontSize',           st.legend_size, ...
        'DefaultLineLineWidth',            st.line_width, ...
        'DefaultAxesTickLabelInterpreter', 'latex', ...
        'DefaultTextInterpreter',          'latex', ...
        'DefaultLegendInterpreter',        'latex');
end

function style_light_axes(ax, st)
    set(ax, 'Color', [1 1 1], ...
            'XColor', [0 0 0], 'YColor', [0 0 0], 'ZColor', [0 0 0], ...
            'FontName', st.font_name, 'FontSize', st.font_size, ...
            'LineWidth', 0.75, 'Box', 'on', 'TickDir', 'in', ...
            'XGrid', 'on', 'YGrid', 'on', ...
            'GridColor', [0.15 0.15 0.15], 'GridAlpha', 0.25);
end

function style_light_legend(lgd, st)
    set(lgd, 'Box', 'off', ...
             'Color', 'none', ...
             'TextColor', [0 0 0], ...
             'FontSize', st.legend_size, ...
             'Interpreter', 'latex');
end

function style_light_colorbar(cb, lbl, st)
    set(cb, 'Color', [0 0 0], ...
            'FontSize', st.font_size, ...
            'TickLabelInterpreter', 'latex');
    cb.Label.String      = lbl;
    cb.Label.Interpreter = 'latex';
    cb.Label.FontSize    = st.font_size;
    cb.Label.Color       = [0 0 0];
end

function export_ieee(fig, base_path)
    out_dir = fileparts(base_path);
    if ~isempty(out_dir) && ~exist(out_dir, 'dir')
        mkdir(out_dir);
    end

    set(fig, 'Units', 'inches', 'PaperUnits', 'inches');
    pos = get(fig, 'Position');
    set(fig, 'PaperSize', [pos(3), pos(4)], 'PaperPosition', [0.0, 0.0, pos(3), pos(4)]);

    if exist('OCTAVE_VERSION', 'builtin') == 0
        set(fig, 'CreateFcn', 'set(gcbo,''Visible'',''on'')');
        savefig(fig, [base_path '.fig']);
        set(fig, 'CreateFcn', '');
        try
            exportgraphics(fig, [base_path '.pdf'], 'ContentType', 'vector', 'BackgroundColor', 'white');
            exportgraphics(fig, [base_path '.eps'], 'ContentType', 'vector', 'BackgroundColor', 'white');
            exportgraphics(fig, [base_path '.png'], 'Resolution', 600, 'BackgroundColor', 'white');
        catch
            print(fig, [base_path '.pdf'], '-dpdf',  '-painters');
            print(fig, [base_path '.eps'], '-depsc', '-painters');
            print(fig, [base_path '.png'], '-dpng',  '-r600');
        end
    else
        print(fig, [base_path '.pdf'], '-dpdf');
        print(fig, [base_path '.eps'], '-depsc');
        print(fig, [base_path '.png'], '-dpng', '-r600');
    end
    close(fig);
end
