function out = snake_fitting(data, parms)

% Smooth and differentiate data using an adaptive snake fitting algorithm.
% (c) written by Lubos Polerecky, Utrecht University, May 2025

%% input:
% data = an array with two columns, x and y
% parms = a structure with the following fields:
% - snake_half_length
% - max_n
% - p_threshold
% - display_graphs
% - pause_after_each_fit

%% output:
% out = a structure with the following fields:
% x = x from the original data
% y = y from the original data
% xs = x for the smoothed data
% ys = y for the smoothed data
% dydx = first derivative of the smoothed data (dy/dx)
% n_optimal = optimal model (=order of the fitting polynomial, adaptive
%             based on statistical testing)


%% default settings (used if parms is missing or incomplete)

snake_half_length = 10;
max_n = 5;
p_threshold = 0.05;
display_graphs = 0;
pause_after_each_fit = 0;

%% use settings from the input variable parms

if nargin>1
    if isfield(parms,'snake_half_length')
        snake_half_length = parms.snake_half_length;
    end
    
    if isfield(parms,'max_n')
        max_n = parms.max_n;
    end
    
    if isfield(parms,'p_threshold')
        p_threshold = parms.p_threshold;
    end

    if isfield(parms,'display_graphs')
        display_graphs = parms.display_graphs;
    end

    if isfield(parms,'display_graphs')
        display_graphs = parms.display_graphs;
    end

    if isfield(parms,'pause_after_each_fit')
        pause_after_each_fit = parms.pause_after_each_fit;
    end
end

%% processing starts here

% extract x and y
x = data(:,1);
y = data(:,2);
N = length(x);

% initialize output to zeros
xs = zeros(N,1);
ys = xs;
dydxs = xs;
n_optimal = xs;

for central_point = 1:N

    % calculate indices of the sliding window around the central point 
    % using the snake's half length
    ind = (-snake_half_length : snake_half_length) + central_point;
    
    % remove points that fall outside of existing data
    xind_offset = length(find(ind<1));
    ind = ind(ind>=1 & ind<=N);

    % select x and y values to be fitted
    xsel = x(ind); ysel = y(ind);

    % fit the data with multiple models (for now only polynomials are used)
    [p0, ~, mu0] = polyfit(xsel, ysel, 0);
    [p1, ~, mu1] = polyfit(xsel, ysel, 1);
    [p2, ~, mu2] = polyfit(xsel, ysel, 2);
    [p3, ~, mu3] = polyfit(xsel, ysel, 3);
    [p4, ~, mu4] = polyfit(xsel, ysel, 4);
    [p5, ~, mu5] = polyfit(xsel, ysel, 5);
    
    % more complex models may be used in the future
    %ft = fittype('a*exp(-b*x) + c','indep','x');
    %m6 = fit(xsel, ysel, ft, 'start',[-2*std(ysel), 1/std(xsel), mean(ysel)]); 

    % calculate predictions (y) and the first derivatives (dy/dx) for each 
    % model (polynomial)  
    [y0, dydx0] = model_predictions(xsel, mu0, p0);
    [y1, dydx1] = model_predictions(xsel, mu1, p1);
    [y2, dydx2] = model_predictions(xsel, mu2, p2);
    [y3, dydx3] = model_predictions(xsel, mu3, p3);
    [y4, dydx4] = model_predictions(xsel, mu4, p4);
    [y5, dydx5] = model_predictions(xsel, mu5, p5);
    
    % more complex models may be used in the future
    %x0 = xsel; 
    %y6 = m6(x0);

    % assemble model predictions, 1st derivatives and lengths of model
    % parameters 
    ypred = [ysel y0];
    dydxpred = dydx0;
    np = [length(xsel) length(p0)];
    
    if max_n>0
        ypred = [ypred y1];
        dydxpred = [dydxpred dydx1];
        np = [np length(p1)];
    end
    
    if max_n>1
        ypred = [ypred y2];
        dydxpred = [dydxpred dydx2];
        np = [np length(p2)];
    end
    
    if max_n>2
        ypred = [ypred y3];
        dydxpred = [dydxpred dydx3];
        np = [np length(p3)];
    end
    
    if max_n>3
        ypred = [ypred y4];
        dydxpred = [dydxpred dydx4];
        np = [np length(p4)];
    end
    
    if max_n>4
        ypred = [ypred y5];
        dydxpred = [dydxpred dydx5];
        np = [np length(p5)];
    end
        
    % find the optimal model: take it if it yields significantly lower SSR
    % than the model with a lower number of parameters
    [pvals, ~, ~] = find_signif_model(ypred, np);
    p_optimal = find([0 pvals]<p_threshold, 1, 'last');    
    
    % this is the final output: optimal fitting model, the smoothed value
    % and the corresponding 1st derivative, calculated from the optimal
    % fitting model (polynomial)
    n_optimal(central_point) = p_optimal - 1;
    xs(central_point) = xsel(snake_half_length+1 - xind_offset);
    ys(central_point) = ypred(snake_half_length+1 - xind_offset, n_optimal(central_point)+2);
    dydxs(central_point) = dydxpred(snake_half_length+1 - xind_offset, n_optimal(central_point)+1);

    % generate output
    out.x = x; % original data, x
    out.y = y; % original data, y
    out.xs = xs; % smoothed data, x
    out.ys = ys; % smoothed data, y
    out.dydxs = dydxs; % dy/dx of the smoothed data
    out.n_optimal = n_optimal; % optimal model (polynomial order)

    % display results graphically (useful during debugging)
    if display_graphs

        figure(111);
        subplot(2,1,1);
        hold off

        % add all data
        plot(x, y, 'ko', 'MarkerSize', 6, 'MarkerFaceColor','#bbbbbb');
        xlim([min(x) max(x)]);
        ylabel('s(t)')
        xlabel('t')

        % mark selected (fitted) data points        
        hold on
        plot(xsel, ysel, 'ko', 'MarkerSize', 8, 'MarkerFaceColor','#888888');
        
        oo = n_optimal(central_point);

        % add model predictions
        switch oo
            case 0
                plot(xsel, y0, 'r-', 'linewidth', 1.5);
            case 1
                plot(xsel, y1, 'r-', 'linewidth', 1.5);
            case 2
                plot(xsel, y2, 'r-', 'linewidth', 1.5);
            case 3
                plot(xsel, y3, 'r-', 'linewidth', 1.5);
            case 4 
                plot(xsel, y4, 'r-', 'linewidth', 1.5);
            case 5
                plot(xsel, y5, 'r-', 'linewidth', 1.5);
        end
        %plot(x0, y6, 'k--', 'linewidth', 3);

        % add central point
        plot(x(central_point), y(central_point), 'ks', 'MarkerSize', 11, 'LineWidth', 2);
        % and its smoothed version
        plot(xs(central_point), ys(central_point), 'ks', 'MarkerSize', 17, 'LineWidth', 2);
        title(sprintf('N_{optim} = %d', n_optimal(central_point)));

        % plot 1st derivatives
        subplot(2,1,2);
        
        if central_point == 1
            hold off;
            plot(xs(central_point), dydxs(central_point), 'ko', 'MarkerSize', 8, 'LineWidth', 1);
            title(sprintf('N_{optim} = %d', n_optimal(central_point)));
            ylabel('ds/dt')
            xlabel('t')
            xlim([min(x) max(x)]);
            hold on
        else
            plot(xs(central_point), dydxs(central_point), 'ko', 'MarkerSize', 8, 'LineWidth', 1);
            title(sprintf('N_{optim} = %d', n_optimal(central_point)));
        end

        % make a pause
        if pause_after_each_fit>=2
            input(sprintf('i=%d/%d done. Press enter to continue.', central_point, N));
        else
            fprintf(1, 'i=%d/%d done.\n', central_point, N);
            pause(pause_after_each_fit);
        end
           
    end

end

%% internally used functions

    function [y, dydx] = model_predictions(xsel, mu, p)
        xp = (xsel-mu(1))/mu(2); 
        dx = mu(2);
        y = polyval(p, xp);
        switch length(p)
            case 2, dydx = p(1)/dx * ones(size(xp));
            case 3, dydx = ( 2*p(1)*xp + p(2) )/dx;
            case 4, dydx = ( 3*p(1)*xp.^2 + 2*p(2)*xp + p(3) )/dx;
            case 5, dydx = ( 4*p(1)*xp.^3 + 3*p(2)*xp.^2 + 2*p(3)*xp + p(4) )/dx;
            case 6, dydx = ( 5*p(1)*xp.^4 + 4*p(2)*xp.^3 + 3*p(3)*xp.^2 + 2*p(4)*xp + p(5) )/dx;            
            otherwise, dydx = 0*ones(size(xp));
        end
    end

    function [p_values, ssr, df] = find_signif_model(y, np)
        Lnp = length(np);
        ssr = zeros(1, Lnp-1); df  = ssr;

        for i=2:Lnp
            % sum of squared residuals
            ssr(i-1) = sum( (y(:,i) - y(:,1)).^2 );
            % degrees of freedom
            df(i-1) = np(1) - np(i);
        end

        p_values = nan(1, Lnp-2);
        for i=1:(Lnp-2)
            if ssr(i+1)<ssr(i)
                p_values(i) = compare_models(ssr, df, i, i+1);
            end
        end

    end

    function pval = compare_models(ssr, df, i, j)
        % compare model j to model i

        % calculate the F value    
        ssr_factor = ssr(i) - ssr(j);
        df_factor  = df(i)  - df(j);
        ms_factor = ssr_factor/df_factor;
        ms_j = ssr(j)/df(j);
        Fval = ms_factor/ms_j;

        % significance of how much better model_j is compared to model_i
        pval = 1 - fcdf(Fval, abs(df_factor), df(j));

    end

if display_graphs == 0
    fprintf(1,'Set display_graphs=1 if you want to observe the snake fitting.\n');
else
    fprintf(1,'Set display_graphs=0 if you do NOT want to observe the snake fitting.\n');
end

end % of the snake_fitting function