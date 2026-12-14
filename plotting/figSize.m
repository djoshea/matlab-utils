function sz = figSize(newSize, figh, varargin)
% figsize([width height], figh)
% figsize([width height]) - uses gcf by default
% 
% Sizes figure to height x width in cm


if nargin < 2
    figh = gcf;
end

p = inputParser();
p.addParameter('undock', true, @islogical);
p.addParameter('paperPositionMode', 'auto', @ischar);
p.parse(varargin{:});

set(figh, 'PaperUnits' ,'centimeters');
set(figh, 'Units', 'centimeters');
figPos = get(figh(1),'Position');
sz = [figPos(3), figPos(4)];

% return current figsize as [w h] in cm
if nargin == 0
    return;
end

assert(numel(newSize) == 2, 'New size must be [width height] vector');

% undock visible figures; invisible ones are handled by sizeInvisibleFigure below, which must
% start from the figure's current window style
isVisible = arrayfun(@(f) strcmp(get(f, 'Visible'), 'on'), figh);
if p.Results.undock && any(isVisible)
    set(figh(isVisible), 'WindowStyle', 'normal');
end

% force refresh
drawnow;

if any(isnan(newSize))
    % set other dimension to preserve aspect ratio
    if all(isnan(newSize))
        error('Must specify at least one of width or height');
    end
    
    aspectHOverW = sz(2) / sz(1);
    
    if isnan(newSize(1))
        % compute width
        newSize(1) = newSize(2) / aspectHOverW;
    else
        newSize(2) = newSize(1) * aspectHOverW;
    end
end
        
set(figh, 'PaperUnits' ,'centimeters');
set(figh, 'Units', 'centimeters');
figPos = get(figh(1),'Position');

set(figh, 'PaperPositionMode', p.Results.paperPositionMode);
newPos = [figPos(1), figPos(2), newSize];

isDocked =  strcmp(get(figh, 'WindowStyle'), 'docked');

for i = 1:numel(figh)
    if ~isVisible(i) && p.Results.undock
        sizeInvisibleFigure(figh(i), newSize);
        isDocked(i) = false; % setting the size undocks it
    elseif ~isDocked(i)
        set(figh(i), 'Position', newPos);
    end
    % Remember the requested [width height] in cm, as passed here (i.e. already multiplied by
    % FIGURE_SIZE_SCALE when called through figSizeScale). Exporters call figRestoreRequestedSize,
    % which compares this against Position and puts the size back if an invisible figure lost it.
    % App data rather than UserData: imatlab_pre_execute writes the figure's UserData.
    setappdata(figh(i), 'figSizeRequestedCm', newSize);

    if isDocked(i) || strcmp(p.Results.paperPositionMode, 'manual')
        set(figh(i), 'PaperPosition', newPos);
    end
end

sz = newSize;

end

function sizeInvisibleFigure(figh, sizeCm)
% Set the [width height] in cm of a figure with Visible off, leaving it undocked.
%
% An invisible figure's standalone window takes its size when the window comes into existence
% (first drawnow of a WindowStyle 'normal' figure, or the moment a docked figure is undocked) and
% does not follow later Position changes (seen in R2026b). After such a change Position reads
% back the new size, but the window and its canvas keep the old one: print renders at the old
% size and scales the result, so text comes out too small or too large relative to the layout,
% and the window can later report its old size back, silently reverting Position with no
% SizeChangedFcn.
%
% Docking the figure discards the stale window, and setting Position on a docked figure undocks
% it into a new window of that size. Both steps complete asynchronously, so wait for each:
%   docked:   WindowStyle is 'docked', OuterPosition height equals Position height (no title
%             bar), and the figure origin is [1 1] px
%   undocked: OuterPosition height exceeds Position height (title bar reported)
% A figure that is already docked has no standalone window, so it skips the first step.
tol = 1; % px
timeout = 2; % s

set(figh, 'Units', 'pixels');
if ~strcmp(get(figh, 'WindowStyle'), 'docked')
    drawnow; % make sure the window exists, so that docking has something to act on
    set(figh, 'WindowStyle', 'docked');
    t = tic;
    while true
        drawnow;
        pos = get(figh, 'Position');
        outerPos = get(figh, 'OuterPosition');
        if strcmp(get(figh, 'WindowStyle'), 'docked') && abs(outerPos(4) - pos(4)) <= tol && ...
                all(abs(pos(1:2) - 1) <= tol)
            break;
        end
        if toc(t) > timeout
            warning('figSize:dockNotLanded', ...
                ['Invisible figure did not finish docking within %.1f s; ' ...
                'the size set by figSize may not reach its window'], timeout);
            break;
        end
        pause(0.02);
    end
end

set(figh, 'Units', 'centimeters');
pos = get(figh, 'Position');
set(figh, 'Position', [pos(1:2), sizeCm(:)']);

set(figh, 'Units', 'pixels');
t = tic;
while true
    drawnow;
    pos = get(figh, 'Position');
    outerPos = get(figh, 'OuterPosition');
    if outerPos(4) > pos(4) + tol
        break;
    end
    if toc(t) > timeout
        warning('figSize:undockNotLanded', ...
            ['Invisible figure did not finish undocking within %.1f s after its size was set; ' ...
            'its window may not have the requested size yet'], timeout);
        break;
    end
    pause(0.02);
end
set(figh, 'Units', 'centimeters');
end
