function process_FeSP_data(sig, ds)
%%
% A Matlab function for processing S/P/Fe2 data acquired in the study by
% Mingkai Ma, Lubos Polerecky and Thilo Behrends (2026).
%
% Coding: Lubos Polerecky, Utrecht University, May 2025 (l.polerecky@uu.nl)
%
% The function uses the adaptive snake fitting algorithm, implemented in
% the file snake_fitting.m. This function is called within the function
% process_dataset implemented down below. 
%
%% Instructions (by LP) to tune the snake-fitting algorithm (17-05-2025)
% - choose dataset (7373, 7383, 8373, 8383)
% - choose signal ('S', 'P', 'Fe2')
% - specify the snake_half_length for the 1st and 2nd smoothing step
% - specify the maximum polynomial order for the 1st and 2nd smoothing step
% - SET DISPLAY_GRAPHS TO 1 OR 0 IF YOU DO, OR DO NOT, WANT TO OBSERVE THE 
%   PROGRESS OF SNAKE FITTING (L.88)
% - modify pause_after_each_fit to adjust the speed with which the
%   snake-fitted data are displayed (effective only if display_graphs==1)
%
%% Notes: 
% The current settings have been optimized by LP, but one may want to
% explore other parameter values to see whether the results can be
% improved. 
%
%% Output:
% The CSV output contains the smoothed values of y (where y is either S, P
% or Fe2), the time derivative (dy/dt), and the net consumption or
% production rates calculated according to two approaches:
% (a) R = (Cin-C1)/tau - dC1/dt
% (b) R = (C2-C1)/tau + dC2/dt - dC1/dt
% where C1 and C2 are the measured concentrations as a function of time for
% a particular experimental treatment and during a control experiment
% (i.e., without Lep), respectively.
% The PNG output contains the corresponding graphs.
%
%% To run the scenarios implemented in this function, enter one of the 
% following commands in Matlab console:
% process_FeSP_data('S',1)    % this also shows the snake fitting progress
% process_FeSP_data('S',7373)
% process_FeSP_data('S',7383)
% process_FeSP_data('S',8373)
% process_FeSP_data('S',8383)
%
% process_FeSP_data('P',7373)
% process_FeSP_data('P',7383)
% process_FeSP_data('P',8373)
% process_FeSP_data('P',8383)
%
% process_FeSP_data('Fe2',7373)
% process_FeSP_data('Fe2',7383)
% process_FeSP_data('Fe2',8373)
% process_FeSP_data('Fe2',8383)


%% default input:

%% dataset and the corresponding snake parameters (see below for details)
dataset = 7373;

%% signal to be processed
signal = 'S';

% use input provided by the user
if nargin>0
    signal = sig;
end
if nargin>1
    dataset = ds;
end

%% folders with input and output data
fldname_in  = 'input_csv/';
fldname_out = 'output_csv/';
fldname_png = 'output_png/';

%% specify the x and y limits of the graphs, depending on the signal
% all hard-coded based on the actual data
xlims = [0 425];
switch signal
    case 'S', ylims = {[0 2], [-2 8]*1e-2, [0 7]*1e-2, [0 7]*1e-2};
    case 'P', ylims = {[0 0.017], [-2 5]*1e-4, [0 8]*1e-4, [0 8]*1e-4};
    case 'Fe2', ylims = {[0 0.12], [-50 50]*1e-4, [0 50]*1e-4, [0 50]*1e-4};
end

%% define other parameters
p_threshold = 0.05; % threshold p-value used when comparing models
display_graphs = 0; % display the snake during fitting (useful during debugging)
pause_after_each_fit = 0.02; % choose 2 or more for manual progress

%% colors used in the output graphs
colors = {'#666666', '#00a4da', '#34caea', '#c13d40', '#dc8d8d'};
%colors = {'k', 'r', 'g', 'b', 'c'};

%% define files with the input data for a specific experiment
% Within each block, also define the corresponding snake parameters,
% residence times (taui), reference dataset (ref_id corresponding to an
% experiment without Lep), and the figure number where the output will be
% plotted.

if dataset==7373 % experimental runs for pH 7.3/7.3

    csvname = {'pH7373R1_updated.csv', ...
               'pH7373R2_updated.csv', ...
               'pH7373R3_updated.csv', ...
               'pH7373R4_updated.csv', ...
               'pH7373R5_updated.csv'};

    switch signal
        case 'S'
            snake_half_length = {[9 6], [9 6], [7 6], [11 6], [9 6]};
            max_n = {[5 3], [5 3], [4 4], [5 3], [5 4]};
            Cin = 1.61;
            fac = 1;
        case 'Fe2'
            snake_half_length = {[5 3], [5 3], [4 3], [5 4], [4 3]};
            max_n = {[5 4], [5 4], [5 3], [5 4], [4 3]};
            Cin = 0;
            fac = -1;
        case 'P'
            snake_half_length = {[6 5], [6 5], [6 5], [6 5], [6 5]};
            max_n = {[4 3], [4 3], [4 3], [4 3], [4 3]};
            Cin = 0;
            fac = -1;
    end

    ref_id = 1;
    taui = [25, 25, 25, 25, 25];
    fignum0 = 1;

end

if dataset==7383 % experimental runs for pH 7.3/8.3

    csvname = {'pH7383R1_updated.csv', ...
               'pH7383R2_updated.csv', ...
               'pH7383R3_updated.csv', ...
               'pH7383R4_updated.csv', ...
               'pH7383R5_updated.csv'};
    

    switch signal
        case 'S'
            snake_half_length = {[10 6], [12 6], [8 5], [9 6], [6 4]};
            max_n = {[5 3], [4 3], [4 2], [5 3], [5 3]};
            Cin = 1.55; 
            fac = 1;
        case 'Fe2'
            snake_half_length = {[7 4], [7 4], [7 3], [4 3], [4 3]};
            max_n = {[4 3], [4 3], [4 3], [3 4], [3 2]};
            Cin = 0;
            fac = -1;
        case 'P'
            snake_half_length = {[7 4], [7 4], [8 5], [10 4], [10 4]};
            max_n = {[4 3], [4 3], [4 3], [5 3], [5 3]};
            Cin = 0;
            fac = -1;
    end
    
    ref_id = 1;
    taui = [25, 25, 25, 25, 25];
    fignum0 = 10;

end

if dataset==8373 % experimental runs for pH 8.3/7.3

    csvname = {'pH8373R1_updated.csv', ...
               'pH8373R2_updated.csv', ...
               'pH8373R3_updated.csv', ...
               'pH8373R4_updated.csv', ...
               'pH8373R5_updated.csv'};
    
    switch signal
        case 'S'
            snake_half_length = {[7 3], [7 7], [7 7], [7 8], [11 9]};
            max_n = {[5 4], [3 3], [3 3], [5 3], [4 4]};
            Cin = 1.786;
            fac = 1;
        case 'Fe2'
            snake_half_length = {[4 3], [9 5], [9 5], [9 5], [9 5]};
            max_n = {[3 2], [4 2], [4 2], [4 2], [4 2]};
            Cin = 0;
            fac = -1;
        case 'P'
            snake_half_length = {[10 4], [10 4], [10 4], [12 5], [13 9]};
            max_n = {[5 3], [5 3], [5 3], [5 4], [2 2]};
            Cin = 0;
            fac = -1;
    end
    
    ref_id = 1;
    taui = [25, 25, 25, 25, 25];
    %taui = [24, 61, 61, 61, 20]; % tested alternatives
    fignum0 = 20;

end

if dataset==8383 % experimental runs for pH 8.3/8.3

    csvname = {'pH8383R1_updated.csv', ...
               'pH8383R2_updated.csv', ...
               'pH8383R3_updated.csv', ...
               'pH8383R4_updated.csv', ...
               'pH8383R5_updated.csv'};
    
    switch signal
        case 'S'
            snake_half_length = {[11 9], [11 8], [11 8], [5 8], [14 5]};
            max_n = {[4 4], [2 3], [2 3], [3 3], [3 3]};
            Cin = 1.8;
            fac = 1;
        case 'Fe2'
            snake_half_length = {[9 5], [9 4], [9 4], [9 5], [9 5]};
            max_n = {[4 2], [4 3], [4 3], [4 2], [4 3]};
            Cin = 0;
            fac = -1;
        case 'P'
            snake_half_length = {[13 9], [13 9], [13 9], [8 8], [12 10]};
            max_n = {[2 2], [2 2], [2 2], [5 4], [4 4]};
            Cin = 0;
            fac = -1;
    end

    ref_id = 1;
    taui = [25, 25, 25, 25, 25];
    %taui = [24, 61, 61, 65, 25]; % tested alternatives
    fignum0 = 30;

end

if dataset==1 % ONLY ONE experimental run

    csvname = {'pH7383R5_updated.csv'};

    switch signal
        case 'S'
            snake_half_length = {[9 6]};
            max_n = {[5 4]};
            Cin = 1.61;
            fac = 1;
    end

    ref_id = 1;
    taui = 25;
    fignum0 = 1;
    display_graphs = 1; % display snake fitting progress

end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% the processing starts here
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% 1. calculate smoothed data and the corresponding first derivatives
% This is where the snake-fitting algorithm is used (see implementation of
% the function process_dataset below).
out = cell(1,length(csvname));
for ii=1:length(csvname)

    out{ii} = process_dataset([fldname_in csvname{ii}], ...
        signal, snake_half_length{ii}, max_n{ii}, ...
        p_threshold, display_graphs, pause_after_each_fit);

end

%% 2. estimate net reaction rates from the smoothed data and first derivatives
% two approaches are used:
% (a) R = (Cin-C1)/tau - dC1/dt
% (b) R = (C2-C1)/tau + dC2/dt - dC1/dt 
% where
% 1=experiment with Lep, 2=experiment without Lep

if isempty(out{1})

    fprintf(1,'No output generated. Exiting.\n');

else

    out_ref = out{ref_id};
    t2      = out_ref.x_fin;
    C2      = out_ref.y_fin;
    dC2dt   = out_ref.dy_fin;
    Ra = nan(length(t2), length(out));
    Rb = Ra;
    Rb1 = Rb;
    Rb2 = Rb;
    
    for ii=1:length(out)
        o = out{ii};
        t1 = o.x_fin;
        C1 = o.y_fin;
        dC1dt = o.dy_fin;
        % account for (sometimes) unequal lengths of the data sets 
        ind = find(t2<=max(t1));
        tau = taui(ii);
        Ra(ind, ii) = (Cin - C1(ind)) / tau - dC1dt(ind);
        Rb1(ind, ii) = (C2(ind) - C1(ind)) / tau;
        Rb2(ind, ii) = dC2dt(ind) - dC1dt(ind);
        Rb(ind, ii)   = Rb1(ind, ii) + Rb2(ind, ii);
    end

%% plot results

    %% separately for each dataset
    for ii=1:length(out)

        fname = csvname{ii};
        o = out{ii};

        figure(fignum0+ii);
    
        %% original & smoothed signals
        % for both the control and experimental runs
        subplot(2,2,1);
        hold off;
        plot(out_ref.x, out_ref.y, 'go', 'MarkerSize', 5);
        hold on
        plot(out_ref.x_fin, out_ref.y_fin, 'g-');
        plot(o.x, o.y, 'rs', 'MarkerSize', 5);
        plot(o.x_fin, o.y_fin, 'r-');
    
        xlabel('time (min)');
        ylabel(sprintf('%s (mM)', signal));
        title(sprintf('Data (%s)',fname(1:strfind(fname,'_')-1)));
        legend({'C2 (exp)', 'C2 (smoothed)',...
            'C1 (exp)', 'C1 (smoothed)'}, ...
        'Location','southeast', 'box','off');
    
        %% 1st derivative together with the dilution term (Cin-C)/tau
        % for the experimental and control run
        subplot(2,2,2);
        hold off;
        plot(out_ref.x_fin, out_ref.dy_fin, 'g-.');
        hold on;
        tau = taui(ii);
        plot(out_ref.x_fin, (Cin - out_ref.y_fin)/tau, 'g--');
        plot(o.x_fin, o.dy_fin, 'r--');
        plot(o.x_fin, (Cin - o.y_fin)/tau, 'r-.');
        plot(t2, Ra(:,ii), 'r-', 'LineWidth',1);

        xlabel('time (min)');
        ylabel('(mM min^{-1})');
        title('1st derivative vs. dilution');
        legend({'dC2/dt', '(C_{in}-C2)/\tau', ...
            'dC1/dt', '(C_{in}-C1)/\tau', 'net rate (R_a)'}, ...
            'Location','northeast', 'Box','off');
    
        %% rate terms, approach b
        subplot(2,2,3);
        hold off;
        plot(t2, Rb1(:,ii), 'b--');
        hold on;
        plot(t2, Rb2(:,ii), 'b-.');
        plot(t2, Rb(:,ii), 'b-', 'LineWidth',1);
    
        title('Removal rate (approach b)')
        xlabel('time (min)');
        ylabel('(mM min^{-1})');
        legend({'(C2 - C1)/tau', 'dC2/dt - dC1/dt', 'net rate (R_b)'}, ...
            'Location','northeast', 'Box','off');
    
        subplot(2,2,4);
        hold off;
        plot(t2, Ra(:,ii), 'r-', 'LineWidth',1);
        hold on;
        plot(t2, Rb(:,ii), 'b-', 'LineWidth',1);
    
        xlabel('time (min)');
        ylabel('(mM min^{-1})');        
        title(sprintf('Net removal rate (%s)',fname(1:strfind(fname,'_')-1)));
        legend({'R_a = (Cin - C1)/tau - dC1dt', ...
            'R_b = (C2 - C1)/tau + dC2/dt - dC1/dt'}, ...
            'Location','northeast', 'Box','off');
    
        % for a breakpoint
        %a=0;
    
    end
    
    %% together for all datasets from a specific experiment
    fx = figure(fignum0);
    
    % data, experimental and smoothed
    subplot(2,2,1);
    hold off;

    for ii=1:length(out)
        o = out{ii};
        plot(o.x, o.y, 'o', 'MarkerSize', 3, 'MarkerEdgeColor',colors{ii});
        if ii==1, hold on; end
    end
    for ii=1:length(out)
        o = out{ii};
        plot(o.x_fin, o.y_fin, '-', 'Color',colors{ii}, 'LineWidth',1);
    end
    xlabel('time (min)');
    ylabel(sprintf('%s (mM)', signal));
    title(sprintf('Dataset: pH %.1f/%.1f',floor(dataset/100)/10, rem(dataset,100)/10));
    legend({'R1','R2','R3','R4','R5'}, ...
        'Location','southeast', 'box', 'off')
    xlim(xlims);
    ylim(ylims{1});
    
    % first derivative
    subplot(2,2,2);
    hold off;
    
    for ii=1:length(out)
        o = out{ii};
        plot(o.x_fin, o.dy_fin, '-', 'Color',colors{ii}, 'LineWidth',1);
        if ii==1, hold on; end
    end
    xlabel('time (min)');
    ylabel(sprintf('d%s/dt (mM min^{-1})', signal));
    title('1^{st} derivative');
    xlim(xlims);
    ylim(ylims{2});
    
    % net rate, approach (a)
    subplot(2,2,3);
    hold off;
    
    for ii=2:length(out)
        plot(t2, fac * Ra(:,ii), '-', 'Color',colors{ii}, 'LineWidth', 1);
        if ii==2, hold on; end
    end
    xlabel('time (min)');
    ylabel('Net rate, R_a (mM min^{-1})');
    title('R_a = (C_{in} - C_1)/\tau - dC_1/dt');
    legend({'R2','R3','R4','R5'},'Location','northeast', 'box', 'off')
    xlim(xlims);
    ylim(ylims{3});
    
    % net rate, approach (b)
    subplot(2,2,4);
    hold off;
    
    for ii=2:length(out)
        plot(t2, fac * Rb(:,ii), '-', 'Color',colors{ii}, 'LineWidth', 1);
        if ii==2, hold on; end
    end
    xlabel('time (min)');
    ylabel('Nate rate, R_b (mM min^{-1})');
    title('R_b = (C_2 - C_1)/\tau + dC_2/dt - dC_1/dt');
    legend({'R2','R3','R4','R5'}, 'Location','northeast', 'Box','off')
    xlim(xlims);
    ylim(ylims{4});
    
    % for a breakpoint
    %a=0;
    
%% export results

    % as csv
    for ii=1:length(out)
        o = out{ii};
        data_out = [o.x_fin, o.y_fin, o.dy_fin, ...
            Ra(1:length(o.x_fin),ii), Rb(1:length(o.x_fin),ii)];
        data_out = array2table(data_out, ...
            "VariableNames",{'t','C','dC.dt','Rnet.a', 'Rnet.b'});
        if ~isfolder(fldname_out)
            mkdir(fldname_out)
        end
        fname_out = [fldname_out csvname{ii}];
        [a, b, c] = fileparts(fname_out);
        b = sprintf('%s_%s_%d_%d', b, signal, ...
            snake_half_length{ii});
        fname_out = [a, filesep, b, c];
        writetable(data_out, fname_out);
        fprintf(1,'Data exported to %s\n', fname_out);
    end

    % as png
    if ~isfolder(fldname_png)
        mkdir(fldname_png)
    end
    fname_png = sprintf('%spH%d_%s.png', fldname_png, dataset, signal);
    print(fx, fname_png, '-dpng', '-r200');
    fprintf(1,'Graphs exported to %s\n', fname_png);

end

end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% internally used functions
%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function o = process_dataset(infile, ...
    signal, snake_half_length, max_n, ...
    p_threshold, display_graphs, pause_after_each_fit)

o = [];

if ~isfile(infile)
    fprintf(1,'File %s not found.\nDid you perhaps forget to add %s at the end of the folder name?\n',...
        infile, filesep);
else

    % load data
    d = readtable(infile);
    
    % extract the correct columns and non-empty values
    data = table2array( d(:,{'time', signal}) );
    data = data(~isnan(data(:,2)), :);
    
    % assemble snake-fitting parameters
    parms.snake_half_length = snake_half_length(1);
    parms.max_n = max_n(1);
    parms.p_threshold = p_threshold;
    parms.display_graphs = display_graphs;
    parms.pause_after_each_fit = pause_after_each_fit;
    
    %% this is where the adaptive snake-fitting algorithm is used
    % (for the first time) 
    out = snake_fitting(data, parms);
    
    % extract output
    x = out.x;
    y = out.y;
    xs = out.xs;
    ys = out.ys;
    dydxs = out.dydxs;
    n_optimal = out.n_optimal;
    
    % update snake parameters for the second run
    parms1 = parms;
    parms1.snake_half_length = snake_half_length(2);
    parms1.max_n = max_n(2);
    
    %% this is where the adaptive snake-fitting algorithm is used again
    % (for the second time)
    data1 = [xs ys];
    out1 = snake_fitting(data1, parms1);
    
    % extract output
    xs1 = out1.xs;
    ys1 = out1.ys;
    dydxs1 = out1.dydxs;
    n_optimal1 = out1.n_optimal;
    
    % for the final output, INTERPOLATE the dy/dx data to denser time points
    dx = 0.5; % time-step in the final output
    x_fin = (0:dx:max(x))';
    y_fin = interp1(xs1, ys1, x_fin, 'linear', ys1(1));
    dy_fin = interp1(xs1, dydxs1, x_fin, 'linear', dydxs1(1));
    
    % include in the final output also the cumulative sum derived from the
    % interpolated derivatives (a reality check)
    y_fin2 = cumsum(dy_fin)*dx + y_fin(1);
    
    %% generate output
    o.x = x;
    o.y = y;
    o.xs = xs;
    o.ys = ys;
    o.xs1 = xs1;
    o.ys1 = ys1;
    o.dydxs = dydxs;
    o.dydxs1 = dydxs1;
    o.n_optimal = n_optimal;
    o.n_optimal1 = n_optimal1;
    o.x_fin = x_fin;  % the most relevant output (x)
    o.y_fin = y_fin;  % the most relevant output (smoothed y)
    o.y_fin2 = y_fin2;
    o.dy_fin = dy_fin; % the most relevant output (dy/dx)

end

end