function export_ieee_figure(fig, basename, fig_dir)
%EXPORT_IEEE_FIGURE  Compatibility wrapper delegating to ieee_style().export.
    st = ieee_style();
    st.export(fig, fullfile(fig_dir, basename));
end
