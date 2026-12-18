function run_all(varargin)
%RUN_ALL  Master execution pipeline for the HAPS-RSU sleep scheduling paper.
%   
%  Manuscript: Capacity-Coupled Roadside-Unit Sleep Scheduling for HAPS-Assisted Rural Corridors: Per-Beam Load 
%  Certificates and a Net-Energy Break-Even Condition
%  Author: Dr. Kayode Popoola
%  
%   run_all() executes the entire reproducible pipeline from a clean state:
%     1. Configures deterministic paths and preserves global RNG state
%     2. Builds the single authoritative configuration (config/build_config.m)
%     3. Initializes isolated MRG32k3a random substreams (config/init_rng_streams.m)
%     4. Runs the automated 8-category validation suite (validation/run_validation_suite.m)
%     5. Runs all deterministic, main-campaign, and Round-2 experiments, saving
%        raw datasets (.mat, .csv) and config/seed/environment metadata
%     6. Generates all manuscript tables (.csv, .tex) from saved datasets
%     7. Generates all IEEE Transactions figures (.pdf, .eps, .png) from saved datasets
%
%   Optional name-value pairs:
%     'n_days'       : number of diurnal replications (default 8)
%     'run_tests'    : run validation suite first (default true)
%     'run_sims'     : run simulations and save datasets (default true)
%     'run_tables'   : export CSV/LaTeX tables from saved data (default true)
%     'run_figures'  : render IEEE figures from saved data (default true)
%     'show_figures' : display figures on screen (default false)
%     'output_root'  : output base directory (default '<repo>/output')

    close all;
    repo_root = fileparts(mfilename('fullpath'));
    subdirs = {'config', 'physics', 'energy', 'optimization', ...
               'experiments', 'validation', 'tables', 'figures'};
    for k = 1:numel(subdirs)
        addpath(fullfile(repo_root, subdirs{k}));
    end

    p = inputParser;
    addParameter(p, 'n_days',       8,     @(x) isnumeric(x) && isscalar(x) && x >= 1);
    addParameter(p, 'run_tests',    true,  @islogical);
    addParameter(p, 'run_sims',     true,  @islogical);
    addParameter(p, 'run_tables',   true,  @islogical);
    addParameter(p, 'run_figures',  true,  @islogical);
    addParameter(p, 'show_figures', false, @islogical);
    addParameter(p, 'output_root',  fullfile(repo_root, 'output'), @ischar);
    parse(p, varargin{:});
    opts = p.Results;

    global_rng_before = rng;
    cleanup_obj = onCleanup(@() rng(global_rng_before)); %#ok<NASGU>

    cfg = build_config('sim.n_days', opts.n_days);
    stream_mgr = init_rng_streams(cfg);

    if opts.run_tests
        fprintf('=== [1/4] Running Automated Clean-Room Validation Suite ===\n');
        assert(run_validation_suite(cfg, stream_mgr), ...
               'run_all:ValidationFailed', 'Automated validation suite failed.');
    end

    run_stamp = datestr(now, 'yyyymmdd_HHMMSS');
    out_dir   = fullfile(opts.output_root, ['run_' run_stamp]);
    data_dir  = fullfile(out_dir, 'data');
    table_dir = fullfile(out_dir, 'tables');
    fig_dir   = fullfile(out_dir, 'figures');
    mkdir(out_dir); mkdir(data_dir); mkdir(table_dir); mkdir(fig_dir);

    paths = struct('root', out_dir, 'data', data_dir, 'tables', table_dir, 'figures', fig_dir);

    if opts.run_sims
        fprintf('=== [2/4] Executing Reproducible Simulation Campaign ===\n');
        run_all_experiments(cfg, stream_mgr, paths);
    end

    if opts.run_tables
        fprintf('=== [3/4] Generating Manuscript Tables from Saved Datasets ===\n');
        generate_all_tables(paths);
    end

    if opts.run_figures
        fprintf('=== [4/4] Generating IEEE Publication Figures from Saved Datasets ===\n');
        generate_all_figures(paths, opts.show_figures);
    end

    fprintf('=== Pipeline Complete: %s ===\n', out_dir);
end
