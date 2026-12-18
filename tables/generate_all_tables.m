function generate_all_tables(paths)
%GENERATE_ALL_TABLES  Export all manuscript tables (.csv and .tex) from saved datasets.
%
%   Reads exclusively from paths.data/*.mat and writes CSV and booktabs-formatted
%   LaTeX tables into paths.tables without running any simulation code.

    % Table 2, 3, 4: Deterministic tables
    S_det = load(fullfile(paths.data, 'det_tables.mat'));
    det = S_det.det;
    writetable(det.array_table,     fullfile(paths.tables, 'T02_array_parameters.csv'));
    writetable(det.breakeven_table, fullfile(paths.tables, 'T04_breakeven_power.csv'));
    T3 = struct2table(det.link_budget);
    writetable(T3, fullfile(paths.tables, 'T03_link_budget.csv'));

    % Table 6: Diurnal scheduler comparison
    S_b = load(fullfile(paths.data, 'exp_bench.mat'));
    rb = S_b.res_bench;
    tags = {'cert', 'cv', 'ged', 'sc_pred', 'sc_rep'};
    rows_t6 = {};
    for rho = 1:2
        R = rb.(sprintf('rho%d', rho));
        for q = 1:numel(tags)
            s = R.(tags{q});
            rows_t6(end + 1, :) = {rho, tags{q}, s.esr(1), s.esr(2), ...
                s.net_esr(1), s.net_esr(2), s.cov_haps(1), s.cov_haps(2), ...
                s.rate_viol(1), s.snap_load_viol(1), s.Fsleep(1), s.Kbar(1)}; %#ok<AGROW>
        end
    end
    T6 = cell2table(rows_t6, 'VariableNames', {'rho', 'scheduler', 'esr_mean', 'esr_ci95', ...
        'net_esr_mean', 'net_esr_ci95', 'cov_haps_mean', 'cov_haps_ci95', ...
        'rate_shortfall_mean', 'load_viol_frac', 'F_sleep', 'K_bar'});
    writetable(T6, fullfile(paths.tables, 'T06_scheduler_benchmark.csv'));

    % Table 7: Net energy and break-even summary
    S_e = load(fullfile(paths.data, 'exp_energy.mat'));
    re = S_e.res_energy.rows;
    rows_t7 = zeros(numel(re), 10);
    sleep_labels = cell(numel(re), 1);
    for k = 1:numel(re)
        r = re(k);
        sleep_labels{k} = r.sleep;
        rows_t7(k, :) = [r.rho, r.varsigma, r.esr(1), r.net_Pb5(1), r.net_Pb10(1), ...
            r.net_Pb15(1), r.net_Pb20(1), r.net_Pb10_night(1), ...
            r.Pbeam_breakeven(1), r.Pbeam_breakeven(2)];
    end
    T7 = [table(sleep_labels, 'VariableNames', {'sleep_state'}), ...
          array2table(rows_t7, 'VariableNames', {'rho', 'varsigma', 'esr', ...
          'net_Pb5', 'net_Pb10', 'net_Pb15', 'net_Pb20', 'net_Pb10_night', ...
          'breakeven_W_mean', 'breakeven_W_ci95'})];
    writetable(T7, fullfile(paths.tables, 'T07_net_energy_breakeven.csv'));

    % Write LaTeX booktabs summary file
    tex_path = fullfile(paths.tables, 'manuscript_tables.tex');
    fid = fopen(tex_path, 'w');
    fprintf(fid, '%% Auto-generated from saved simulation datasets (clean-room pipeline)\n\n');
    write_latex_table(fid, 'T02 Array Parameters', det.array_table);
    write_latex_table(fid, 'T04 Break-Even Beam Power', det.breakeven_table);
    write_latex_table(fid, 'T06 Diurnal Scheduler Benchmark', T6);
    write_latex_table(fid, 'T07 Net Energy and Break-Even', T7);
    fclose(fid);
end

function write_latex_table(fid, caption_str, tbl)
    fprintf(fid, '%% --- %s ---\n\\begin{tabular}{%s}\n\\toprule\n', ...
            caption_str, repmat('c', 1, width(tbl)));
    vars = strrep(tbl.Properties.VariableNames, '_', '\_');
    fprintf(fid, '%s \\\\\n\\midrule\n', strjoin(vars, ' & '));
    for r = 1:height(tbl)
        cells = cell(1, width(tbl));
        for c = 1:width(tbl)
            val = tbl{r, c};
            if iscell(val), val = val{1}; end
            if isnumeric(val)
                cells{c} = sprintf('%.4g', val);
            else
                cells{c} = strrep(char(val), '_', '\_');
            end
        end
        fprintf(fid, '%s \\\\\n', strjoin(cells, ' & '));
    end
    fprintf(fid, '\\bottomrule\n\\end{tabular}\n\n');
end
