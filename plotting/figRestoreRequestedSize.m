function restored = figRestoreRequestedSize(figh)
% restored = figRestoreRequestedSize(figh)
% restored = figRestoreRequestedSize() - uses gcf by default
%
% Call before exporting a figure. If figSize was used on the figure and the figure no longer has
% the [width height] in cm that figSize requested, sets the size back and warns. Returns a logical
% per figure, true where the size was put back.
%
% An invisible figure can silently lose a size that was set on it (see sizeInvisibleFigure in
% figSize). No SizeChangedFcn fires when that happens, so the figure contents are still laid out
% for the requested size, and printing at the wrong size stretches them. figSize sizes invisible
% figures in a way that avoids this; this check catches any case that slips through, and puts the
% size back through figSize, since a bare Position set would not reach an invisible figure's window.
%
% Only invisible, undocked figures are touched: a visible figure holds its size, and may have been
% resized by hand since figSize was called.

if nargin < 1
    figh = gcf;
end

restored = false(size(figh));
tol = 1.5 * 2.54 / get(groot, 'ScreenPixelsPerInch'); % cm, ~1.5 screen pixels of rounding

for i = 1:numel(figh)
    requestedCm = getappdata(figh(i), 'figSizeRequestedCm');
    if isempty(requestedCm) || strcmp(get(figh(i), 'Visible'), 'on') || ...
            strcmp(get(figh(i), 'WindowStyle'), 'docked')
        continue;
    end
    requestedCm = requestedCm(:)'; % [width height]

    units = get(figh(i), 'Units');
    set(figh(i), 'Units', 'centimeters');
    pos = get(figh(i), 'Position');
    if any(abs(pos(3:4) - requestedCm) > tol)
        figSize(requestedCm, figh(i));
        % redo the layout at the restored size, in case an update ran while the size was wrong
        if exist('AutoAxis', 'class')
            AutoAxis.updateFigure(figh(i));
        end
        warning('figSize:sizeRestored', ...
            'Figure was %s cm, not the %s cm requested through figSize; size restored before export', ...
            mat2str(pos(3:4), 4), mat2str(requestedCm, 4));
        restored(i) = true;
    end
    set(figh(i), 'Units', units);
end

end
