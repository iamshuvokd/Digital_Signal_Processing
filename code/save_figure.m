function save_figure(fig, folder, name)
% SAVE_FIGURE  Export a figure as a PNG for the report.
% Hidden figures are closed after saving; visible ones stay on screen.
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 12 6.2]);
print(fig, fullfile(folder, [name '.png']), '-dpng', '-r150');
if strcmp(get(fig, 'visible'), 'off')
    close(fig);
else
    k = str2double(name(1:2));          % figure number from the file name
    set(fig, 'Name', name, 'Position', [40+30*k, 330-25*k, 1000, 520]);
    drawnow;
end
end
