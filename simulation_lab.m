function window = simulation_lab()
%SIMULATION_LAB 打开图像、绘图、信号和矩阵仿真实验台。
window = figure('Name', 'MATLAB 仿真实验台', 'NumberTitle', 'off', ...
    'MenuBar', 'none', 'ToolBar', 'none', 'Units', 'normalized', ...
    'Position', [0.08 0.12 0.84 0.76], 'Visible', 'off');
tabs = uitabgroup('Parent', window);
imageModule(uitab(tabs, 'Title', '图像处理'));
plotModule(uitab(tabs, 'Title', '函数绘图'));
signalModule(uitab(tabs, 'Title', '信号与频谱'));
matrixModule(uitab(tabs, 'Title', '矩阵运算'));
set(window, 'Visible', 'on');
end

function imageModule(tab)
original = [];
noisy = [];
originalAxes = imageAxes(tab, [0.04 0.13 0.27 0.56], '原始图像');
noisyAxes = imageAxes(tab, [0.365 0.13 0.27 0.56], '加噪图像');
filteredAxes = imageAxes(tab, [0.69 0.13 0.27 0.56], '滤波结果');
control(tab, 'pushbutton', [0.04 0.84 0.14 0.065], '打开图像', @openImage);
control(tab, 'pushbutton', [0.19 0.84 0.14 0.065], '载入示例图', @demoImage);
noiseMenu = control(tab, 'popupmenu', [0.365 0.84 0.16 0.065], ...
    {'椒盐噪声', '高斯噪声', '泊松噪声', '斑点噪声', '均匀噪声'});
control(tab, 'pushbutton', [0.535 0.84 0.1 0.065], '加噪', @addNoise);
filterMenu = control(tab, 'popupmenu', [0.69 0.84 0.16 0.065], ...
    {'维纳滤波', '中值滤波', '高斯滤波', '均值滤波'});
control(tab, 'pushbutton', [0.86 0.84 0.1 0.065], '滤波', @applyFilter);

    function openImage(~, ~)
        if ~imageToolsAvailable(), return; end
        [file, folder] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp;*.tif;*.tiff', '图像文件'});
        if isequal(file, 0), return; end
        try
            [pixels, map] = imread(fullfile(folder, file));
            if ~isempty(map)
                pixels = ind2rgb(pixels, map);
            end
            if ~ismatrix(pixels) && size(pixels, 3) ~= 3
                errordlg('请选择灰度图像或 RGB 图像。', '打开图像');
                return;
            end
            setImage(im2double(pixels));
        catch
            errordlg('无法读取所选图像。', '打开图像');
        end
    end

    function demoImage(~, ~)
        if ~imageToolsAvailable(), return; end
        examplePath = fullfile(fileparts(mfilename('fullpath')), 'assets', 'demo-mecha.jpg');
        if isfile(examplePath)
            setImage(im2double(imread(examplePath)));
            return;
        end
        [x, y] = meshgrid(linspace(-1, 1, 256));
        disk = double(x.^2 + y.^2 < 0.42);
        checker = mod(floor(6*x) + floor(6*y), 2);
        setImage(cat(3, (x+1)/2, 0.2 + 0.6*disk, 0.15 + 0.65*checker));
    end

    function setImage(pixels)
        original = pixels;
        noisy = [];
        showImage(originalAxes, original, '原始图像');
        resetImageAxes(noisyAxes, '加噪图像');
        resetImageAxes(filteredAxes, '滤波结果');
    end

    function addNoise(~, ~)
        if isempty(original)
            errordlg('请先打开图像或载入示例图。', '加噪');
            return;
        end
        switch get(noiseMenu, 'Value')
            case 1
                noisy = imnoise(original, 'salt & pepper', 0.005);
            case 2
                noisy = imnoise(original, 'gaussian', 0.002, 0.0008);
            case 3
                noisy = imnoise(original, 'poisson');
            case 4
                noisy = imnoise(original, 'speckle', 0.02);
            case 5
                noisy = min(original + 0.1*rand(size(original)), 1);
        end
        showImage(noisyAxes, noisy, '加噪图像');
        resetImageAxes(filteredAxes, '滤波结果');
    end

    function applyFilter(~, ~)
        if isempty(original)
            errordlg('请先打开图像或载入示例图。', '滤波');
            return;
        end
        input = noisy;
        if isempty(input), input = original; end
        result = zeros(size(input));
        choice = get(filterMenu, 'Value');
        for channel = 1:size(input, 3)
            plane = input(:, :, channel);
            switch choice
                case 1
                    result(:, :, channel) = wiener2(plane, [5 5]);
                case 2
                    result(:, :, channel) = medfilt2(plane, [3 3]);
                case 3
                    result(:, :, channel) = imfilter(plane, fspecial('gaussian', 5, 0.5), 'symmetric');
                case 4
                    result(:, :, channel) = filter2(fspecial('average', 3), plane);
            end
        end
        showImage(filteredAxes, result, '滤波结果');
    end
end

function available = imageToolsAvailable()
available = exist('imnoise', 'file') ~= 0 && license('test', 'image_toolbox');
if ~available
    errordlg('图像处理需要 Image Processing Toolbox。', '图像处理');
end
end

function ax = imageAxes(parent, position, label)
ax = axes('Parent', parent, 'Units', 'normalized', 'Position', position);
resetImageAxes(ax, label);
end

function resetImageAxes(ax, label)
cla(ax);
axis(ax, 'off');
title(ax, label, 'Visible', 'on');
end

function showImage(ax, values, label)
imshow(values, 'Parent', ax);
title(ax, label, 'Visible', 'on');
end

function plotModule(tab)
ax = axes('Parent', tab, 'Units', 'normalized', 'Position', [0.08 0.12 0.61 0.77]);
curve = [];
labelField(tab, [0.74 0.87 0.23 0.04], '图形');
kind = control(tab, 'popupmenu', [0.74 0.81 0.23 0.055], ...
    {'sin(x)', 'cos(x)', 'exp(x)', 'peaks(x,y)'}, @changePlotType);
labelField(tab, [0.74 0.75 0.23 0.04], 'x 最小值、最大值、步长');
xRange = control(tab, 'edit', [0.74 0.69 0.23 0.055], '-5 5 0.05');
labelField(tab, [0.74 0.63 0.23 0.04], '曲面 y 最小值、最大值');
yRange = control(tab, 'edit', [0.74 0.57 0.23 0.055], '-3 3');
set(yRange, 'Enable', 'off');
labelField(tab, [0.74 0.51 0.23 0.04], '线宽与配色');
width = control(tab, 'popupmenu', [0.74 0.45 0.075 0.055], {'1', '2', '3', '4', '5'}, @stylePlot);
set(width, 'Value', 2);
palette = control(tab, 'popupmenu', [0.82 0.45 0.15 0.055], ...
    {'spring', 'summer', 'autumn', 'winter'}, @stylePlot);
gridToggle = control(tab, 'checkbox', [0.74 0.37 0.105 0.055], '网格', @stylePlot);
boxToggle = control(tab, 'checkbox', [0.86 0.37 0.11 0.055], '边框', @stylePlot);
control(tab, 'pushbutton', [0.74 0.27 0.11 0.065], '绘制', @drawPlot);
control(tab, 'pushbutton', [0.86 0.27 0.11 0.065], '清空', @(~, ~) cla(ax, 'reset'));

    function changePlotType(~, ~)
        if get(kind, 'Value') == 4
            set(yRange, 'Enable', 'on');
        else
            set(yRange, 'Enable', 'off');
        end
    end

    function drawPlot(~, ~)
        selection = get(kind, 'Value');
        limits = numericList(get(xRange, 'String'));
        if ~ismember(numel(limits), [2 3]) || limits(1) >= limits(2)
            errordlg('请输入递增的 x 区间，例如 -5 5 0.05。', '函数绘图');
            return;
        end
        step = 0.05;
        if numel(limits) == 3, step = limits(3); end
        if selection == 4
            yLimits = numericList(get(yRange, 'String'));
            if numel(yLimits) ~= 2 || yLimits(1) >= yLimits(2)
                errordlg('请输入递增的 y 区间，例如 -3 3。', '函数绘图');
                return;
            end
            [x, y] = meshgrid(linspace(limits(1), limits(2), 50), linspace(yLimits(1), yLimits(2), 50));
            surf(ax, x, y, peaks(x, y));
            curve = [];
            view(ax, 3);
            xlabel(ax, 'x'); ylabel(ax, 'y'); zlabel(ax, 'z');
            title(ax, 'peaks(x,y)');
        else
            span = (limits(2)-limits(1))/step;
            if step <= 0 || ~isfinite(span) || span > 100000
                errordlg('步长必须为正，采样点数不得超过 100001。', '函数绘图');
                return;
            end
            x = linspace(limits(1), limits(2), max(2, ceil(span)+1));
            functions = {@sin, @cos, @exp};
            styles = {'-', '--', '-.'};
            labels = get(kind, 'String');
            f = functions{selection};
            curve = plot(ax, x, f(x), styles{selection});
            view(ax, 2);
            xlabel(ax, 'x'); ylabel(ax, labels{selection});
            title(ax, labels{selection});
        end
        stylePlot();
    end

    function stylePlot(varargin)
        palettes = get(palette, 'String');
        colors = colormap(ax, palettes{get(palette, 'Value')});
        if ~isempty(curve) && isgraphics(curve)
            set(curve, 'Color', colors(1, :), 'LineWidth', get(width, 'Value'));
        end
        states = {'off', 'on'};
        grid(ax, states{1 + get(gridToggle, 'Value')});
        box(ax, states{1 + get(boxToggle, 'Value')});
    end
end

function signalModule(tab)
timeAxes = axes('Parent', tab, 'Units', 'normalized', 'Position', [0.08 0.15 0.37 0.55]);
frequencyAxes = axes('Parent', tab, 'Units', 'normalized', 'Position', [0.57 0.15 0.37 0.55]);
labelField(tab, [0.04 0.91 0.11 0.04], '频率 (Hz)');
defaultFreq = control(tab, 'edit', [0.04 0.83 0.10 0.065], '5');
labelField(tab, [0.16 0.91 0.18 0.04], '开始、结束、步长 (s)');
timeRange = control(tab, 'edit', [0.16 0.83 0.18 0.065], '0 2 0.002');
labelField(tab, [0.36 0.91 0.12 0.04], 'FFT 点数');
fftPoints = control(tab, 'edit', [0.36 0.83 0.12 0.065], '2048');
labelField(tab, [0.50 0.91 0.34 0.04], '信号表达式（可选）');
expression = control(tab, 'edit', [0.50 0.83 0.34 0.065], '');
control(tab, 'pushbutton', [0.86 0.83 0.10 0.065], '绘制', @drawSignal);
title(timeAxes, '时域信号');
title(frequencyAxes, '单边幅度谱');

    function drawSignal(~, ~)
        limits = numericList(get(timeRange, 'String'));
        if numel(limits) ~= 3 || limits(1) >= limits(2) || limits(3) <= 0
            errordlg('请输入递增的时间区间和正步长，例如 0 2 0.002。', '信号与频谱');
            return;
        end
        count = (limits(2) - limits(1))/limits(3);
        fs = 1/limits(3);
        if count < 1 || count > 100000 || ~isfinite(fs)
            errordlg('采样点数应在 2 至 100001 之间。', '信号与频谱');
            return;
        end
        n = str2double(get(fftPoints, 'String'));
        if ~isreal(n) || ~isfinite(n) || n ~= fix(n) || n < 2 || n > 262144
            errordlg('FFT 点数应为 2 至 262144 之间的整数。', '信号与频谱');
            return;
        end
        t = limits(1):limits(3):limits(2);
        rawExpression = strtrim(get(expression, 'String'));
        if isempty(rawExpression)
            freq = str2double(get(defaultFreq, 'String'));
            if ~isreal(freq) || ~isfinite(freq) || freq <= 0
                errordlg('请输入正频率。', '信号与频谱');
                return;
            end
            y = sin(2*pi*freq*t);
        else
            y = sinusoidSum(rawExpression, t);
        end
        if isempty(y) || any(~isfinite(y))
            errordlg('请输入有限的正弦或余弦组合，例如 sin(2*pi*5*t)+0.5*cos(2*pi*12*t)。', '信号与频谱');
            return;
        end
        plot(timeAxes, t, y, 'LineWidth', 1.5);
        title(timeAxes, '时域信号'); xlabel(timeAxes, '时间 (s)'); ylabel(timeAxes, '幅值');
        grid(timeAxes, 'on');

        transformed = fft(y, n);
        amplitudes = abs(transformed(1:floor(n/2)+1)) / min(n, numel(y));
        lastDoubledBin = numel(amplitudes) - (mod(n, 2) == 0);
        amplitudes(2:lastDoubledBin) = 2*amplitudes(2:lastDoubledBin);
        frequencies = (0:floor(n/2)) * (fs/n);
        plot(frequencyAxes, frequencies, amplitudes, 'LineWidth', 1.5);
        title(frequencyAxes, '单边幅度谱'); xlabel(frequencyAxes, '频率 (Hz)'); ylabel(frequencyAxes, '幅值');
        grid(frequencyAxes, 'on');
    end
end

function y = sinusoidSum(expression, t)
% Parse signed terms of the form [amplitude*]sin(2*pi*frequency*t).
expression = regexprep(expression, '\s+', '');
y = [];
if isempty(expression) || numel(expression) > 300, return; end
if expression(1) ~= '+' && expression(1) ~= '-'
    expression = ['+' expression];
end
decimal = '(?:\d+(?:\.\d*)?|\.\d+)';
term = ['^(?<sign>[+-])(?:(?<amplitude>' decimal ')\*)?' ...
    '(?<wave>sin|cos)\(2\*pi\*(?<frequency>' decimal ')\*t\)'];
signal = zeros(size(t));
while ~isempty(expression)
    [~, last, ~, ~, ~, parts] = regexp(expression, term, 'once');
    if isempty(last), return; end
    amplitude = 1;
    if ~isempty(parts.amplitude), amplitude = str2double(parts.amplitude); end
    if parts.sign == '-', amplitude = -amplitude; end
    angle = 2*pi*str2double(parts.frequency)*t;
    if strcmp(parts.wave, 'sin')
        signal = signal + amplitude*sin(angle);
    else
        signal = signal + amplitude*cos(angle);
    end
    expression = expression(last+1:end);
end
y = signal;
end

function matrixModule(tab)
x = [];
y = [];
control(tab, 'pushbutton', [0.06 0.88 0.25 0.065], '生成矩阵 X', @generateX);
control(tab, 'pushbutton', [0.375 0.88 0.25 0.065], '生成矩阵 Y', @generateY);
labelField(tab, [0.69 0.90 0.25 0.04], '运算结果');
xView = matrixTable(tab, [0.06 0.50 0.25 0.32]);
yView = matrixTable(tab, [0.375 0.50 0.25 0.32]);
outView = matrixTable(tab, [0.69 0.50 0.25 0.32]);
status = labelField(tab, [0.69 0.42 0.25 0.045], '');
labelField(tab, [0.06 0.41 0.25 0.05], '对 X 和 Y 运算');
binary = control(tab, 'popupmenu', [0.06 0.35 0.25 0.055], {'X + Y', 'X - Y', 'X .* Y', 'X ./ Y'});
control(tab, 'pushbutton', [0.06 0.26 0.25 0.065], '计算', @twoMatrices);
labelField(tab, [0.375 0.41 0.25 0.05], '对 X 运算');
unary = control(tab, 'popupmenu', [0.375 0.35 0.25 0.055], ...
    {'求逆', '特征值', '秩', '最大值', '最小值', '求和', '平均值', ...
    '标准差', '第一行', '转置', '上三角'});
control(tab, 'pushbutton', [0.375 0.26 0.25 0.065], '计算', @oneMatrix);

    function generateX(~, ~)
        x = rand(4);
        showMatrix(xView, x);
        resetResult();
    end

    function generateY(~, ~)
        y = rand(4);
        showMatrix(yView, y);
        resetResult();
    end

    function resetResult()
        set(outView, 'Data', {});
        set(status, 'String', '');
    end

    function twoMatrices(~, ~)
        resetResult();
        if isempty(x) || isempty(y)
            set(status, 'String', '请先生成 X 和 Y。');
            return;
        end
        operations = {@plus, @minus, @times, @rdivide};
        operation = operations{get(binary, 'Value')};
        showMatrix(outView, operation(x, y));
    end

    function oneMatrix(~, ~)
        resetResult();
        if isempty(x)
            set(status, 'String', '请先生成 X。');
            return;
        end
        choice = get(unary, 'Value');
        if choice == 1 && rcond(x) < eps
            set(status, 'String', '矩阵不可逆或接近奇异。');
            return;
        end
        operations = {@inv, @eig, @rank, @(m) max(m(:)), @(m) min(m(:)), ...
            @(m) sum(m(:)), @(m) mean(m(:)), @(m) std(m(:)), ...
            @(m) m(1, :), @transpose, @triu};
        operation = operations{choice};
        showMatrix(outView, operation(x));
    end
end

function table = matrixTable(parent, pos)
table = uitable('Parent', parent, 'Units', 'normalized', 'Position', pos, ...
    'Data', {}, 'ColumnName', [], 'RowName', []);
end

function showMatrix(table, values)
cells = arrayfun(@(value) num2str(value, '%.4g'), values, 'UniformOutput', false);
pixels = getpixelposition(table);
columnWidth = max(45, floor((pixels(3)-10)/size(values, 2)));
set(table, 'Data', cells, 'ColumnWidth', repmat({columnWidth}, 1, size(values, 2)));
end

function values = numericList(input)
values = [];
tokens = regexp(strtrim(input), '[\s,]+', 'split');
number = '^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$';
if all(cellfun(@(token) ~isempty(regexp(token, number, 'once')), tokens))
    converted = str2double(tokens);
    if all(isfinite(converted)), values = converted; end
end
end

function h = labelField(parent, pos, label)
h = control(parent, 'text', pos, label);
set(h, 'HorizontalAlignment', 'left');
end

function h = control(parent, style, pos, label, callback)
h = uicontrol('Parent', parent, 'Style', style, 'Units', 'normalized', ...
    'Position', pos, 'String', label, 'FontSize', 10);
if nargin == 5
    set(h, 'Callback', callback);
end
end
