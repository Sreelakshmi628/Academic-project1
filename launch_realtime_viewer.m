%% Real-Time Interactive 3D Viewer Function with Segmentation
function launch_realtime_viewer(ct_vol, mri_vol, fv_ct, fv_mri, ct_slice, mri_slice, ...
                                ct_seg, mri_seg, ct_labels, mri_labels, fv_ct_seg, fv_mri_seg)
    
    % Create main figure
    fig = figure('Name', 'Real-Time 3D Medical Image Viewer with Segmentation', ...
                 'Position', [50 50 1600 900], ...
                 'Color', [0.15 0.15 0.15], ...
                 'NumberTitle', 'off', ...
                 'MenuBar', 'none', ...
                 'ToolBar', 'figure');
    
    % Create UI layout
    main_panel = uipanel('Parent', fig, 'Position', [0.15 0 0.85 1], ...
                         'BackgroundColor', [0.15 0.15 0.15], 'BorderType', 'none');
    control_panel = uipanel('Parent', fig, 'Position', [0 0 0.15 1], ...
                            'BackgroundColor', [0.2 0.2 0.2], 'BorderType', 'line');
    
    % Create axes
    ax = axes('Parent', main_panel, 'Position', [0.05 0.05 0.9 0.9], ...
              'Color', [0.1 0.1 0.1], 'XColor', 'w', 'YColor', 'w', 'ZColor', 'w');
    
    % Initialize visualization state
    state = struct();
    state.ct_alpha = 0.6;
    state.mri_alpha = 0.6;
    state.show_ct = true;
    state.show_mri = true;
    state.view_mode = 'surface';  % 'surface', 'slices', 'both', 'segmented'
    state.show_segmentation = false;
    state.rotation_speed = 0;
    state.auto_rotate = false;
    state.slice_pos = [round(size(ct_vol,2)/2), round(size(ct_vol,1)/2), round(size(ct_vol,3)/2)];
    
    % Tissue colors for segmentation
    state.tissue_colors_ct = [1 0.2 0.2; 0.9 0.6 0.2; 0.8 0.8 0.2; 0.6 0.6 0.6];
    state.tissue_colors_mri = [0.2 0.8 0.2; 0.2 0.6 0.9; 0.8 0.2 0.8];
    
    % Create graphics objects
    state.patch_ct = [];
    state.patch_mri = [];
    state.patch_ct_seg = [];
    state.patch_mri_seg = [];
    state.slice_handles = [];
    
    % Create Control Panel Elements
    y_pos = 0.95;
    spacing = 0.08;
    
    % Title
    uicontrol('Parent', control_panel, 'Style', 'text', ...
              'String', '3D Viewer Controls', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'FontSize', 11, 'FontWeight', 'bold', ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w');
    y_pos = y_pos - spacing;
    
    % View Mode
    uicontrol('Parent', control_panel, 'Style', 'text', ...
              'String', 'View Mode:', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w', ...
              'HorizontalAlignment', 'left');
    y_pos = y_pos - 0.05;
    
    uicontrol('Parent', control_panel, 'Style', 'popup', ...
              'String', {'3D Surface', 'Slice View', 'Combined', 'Segmented'}, ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.04], ...
              'Callback', @(src,~) change_view_mode(src.Value));
    y_pos = y_pos - spacing;
    
    % Show Segmentation Toggle
    uicontrol('Parent', control_panel, 'Style', 'checkbox', ...
              'String', 'Show Segmentation', 'Value', state.show_segmentation, ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.04], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', [1 0.8 0], ...
              'FontWeight', 'bold', ...
              'Callback', @(src,~) toggle_segmentation(src.Value));
    y_pos = y_pos - spacing;
    
    % CT Alpha
    uicontrol('Parent', control_panel, 'Style', 'text', ...
              'String', 'CT Transparency:', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w', ...
              'HorizontalAlignment', 'left');
    y_pos = y_pos - 0.05;
    
    uicontrol('Parent', control_panel, 'Style', 'slider', ...
              'Min', 0, 'Max', 1, 'Value', state.ct_alpha, ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'Callback', @(src,~) update_ct_alpha(src.Value));
    y_pos = y_pos - spacing;
    
    % MRI Alpha
    uicontrol('Parent', control_panel, 'Style', 'text', ...
              'String', 'MRI Transparency:', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w', ...
              'HorizontalAlignment', 'left');
    y_pos = y_pos - 0.05;
    
    uicontrol('Parent', control_panel, 'Style', 'slider', ...
              'Min', 0, 'Max', 1, 'Value', state.mri_alpha, ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'Callback', @(src,~) update_mri_alpha(src.Value));
    y_pos = y_pos - spacing;
    
    % Toggle CT
    uicontrol('Parent', control_panel, 'Style', 'checkbox', ...
              'String', 'Show CT', 'Value', state.show_ct, ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.04], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w', ...
              'Callback', @(src,~) toggle_ct(src.Value));
    y_pos = y_pos - 0.06;
    
    % Toggle MRI
    uicontrol('Parent', control_panel, 'Style', 'checkbox', ...
              'String', 'Show MRI', 'Value', state.show_mri, ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.04], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w', ...
              'Callback', @(src,~) toggle_mri(src.Value));
    y_pos = y_pos - spacing;
    
    % Auto Rotation
    uicontrol('Parent', control_panel, 'Style', 'checkbox', ...
              'String', 'Auto Rotate', 'Value', state.auto_rotate, ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.04], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w', ...
              'Callback', @(src,~) toggle_rotation(src.Value));
    y_pos = y_pos - 0.06;
    
    % Rotation Speed
    uicontrol('Parent', control_panel, 'Style', 'text', ...
              'String', 'Rotation Speed:', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w', ...
              'HorizontalAlignment', 'left');
    y_pos = y_pos - 0.05;
    
    uicontrol('Parent', control_panel, 'Style', 'slider', ...
              'Min', 0, 'Max', 5, 'Value', 1, ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'Callback', @(src,~) update_rotation_speed(src.Value));
    y_pos = y_pos - spacing;
    
    % Preset Views
    uicontrol('Parent', control_panel, 'Style', 'text', ...
              'String', 'Preset Views:', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.03], ...
              'BackgroundColor', [0.2 0.2 0.2], 'ForegroundColor', 'w', ...
              'HorizontalAlignment', 'left');
    y_pos = y_pos - 0.05;
    
    btn_height = 0.04;
    uicontrol('Parent', control_panel, 'Style', 'pushbutton', ...
              'String', 'Front View', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 btn_height], ...
              'Callback', @(~,~) view(ax, 0, 0));
    y_pos = y_pos - 0.045;
    
    uicontrol('Parent', control_panel, 'Style', 'pushbutton', ...
              'String', 'Side View', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 btn_height], ...
              'Callback', @(~,~) view(ax, 90, 0));
    y_pos = y_pos - 0.045;
    
    uicontrol('Parent', control_panel, 'Style', 'pushbutton', ...
              'String', 'Top View', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 btn_height], ...
              'Callback', @(~,~) view(ax, 0, 90));
    y_pos = y_pos - 0.045;
    
    uicontrol('Parent', control_panel, 'Style', 'pushbutton', ...
              'String', 'Isometric', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 btn_height], ...
              'Callback', @(~,~) view(ax, 45, 30));
    y_pos = y_pos - spacing;
    
    % Reset View
    uicontrol('Parent', control_panel, 'Style', 'pushbutton', ...
              'String', 'Reset View', ...
              'Units', 'normalized', 'Position', [0.05 y_pos 0.9 0.05], ...
              'FontWeight', 'bold', ...
              'Callback', @(~,~) reset_view());
    
    % Initial render
    render_scene();
    
    % Setup rotation timer
    tmr = timer('ExecutionMode', 'fixedRate', 'Period', 0.05, ...
                'TimerFcn', @(~,~) auto_rotate_callback());
    
    % Cleanup on close
    set(fig, 'CloseRequestFcn', @(~,~) cleanup_and_close());
    
    %% Callback Functions
    function change_view_mode(mode)
        switch mode
            case 1
                state.view_mode = 'surface';
            case 2
                state.view_mode = 'slices';
            case 3
                state.view_mode = 'both';
            case 4
                state.view_mode = 'segmented';
                state.show_segmentation = true;
        end
        render_scene();
    end
    
    function toggle_segmentation(val)
        state.show_segmentation = val;
        render_scene();
    end
    
    function update_ct_alpha(val)
        state.ct_alpha = val;
        update_patch_alpha();
    end
    
    function update_mri_alpha(val)
        state.mri_alpha = val;
        update_patch_alpha();
    end
    
    function update_patch_alpha()
        if ~isempty(state.patch_ct) && ishandle(state.patch_ct)
            set(state.patch_ct, 'FaceAlpha', state.ct_alpha);
        end
        if ~isempty(state.patch_mri) && ishandle(state.patch_mri)
            set(state.patch_mri, 'FaceAlpha', state.mri_alpha);
        end
        if ~isempty(state.patch_ct_seg)
            for i = 1:length(state.patch_ct_seg)
                if ~isempty(state.patch_ct_seg{i}) && ishandle(state.patch_ct_seg{i})
                    set(state.patch_ct_seg{i}, 'FaceAlpha', state.ct_alpha * 0.8);
                end
            end
        end
        if ~isempty(state.patch_mri_seg)
            for i = 1:length(state.patch_mri_seg)
                if ~isempty(state.patch_mri_seg{i}) && ishandle(state.patch_mri_seg{i})
                    set(state.patch_mri_seg{i}, 'FaceAlpha', state.mri_alpha * 0.8);
                end
            end
        end
    end
    
    function toggle_ct(val)
        state.show_ct = val;
        render_scene();
    end
    
    function toggle_mri(val)
        state.show_mri = val;
        render_scene();
    end
    
    function toggle_rotation(val)
        state.auto_rotate = val;
        if val
            start(tmr);
        else
            stop(tmr);
        end
    end
    
    function update_rotation_speed(val)
        state.rotation_speed = val;
    end
    
    function auto_rotate_callback()
        if state.auto_rotate && ishandle(ax)
            [az, el] = view(ax);
            view(ax, az + state.rotation_speed, el);
            drawnow;
        end
    end
    
    function reset_view()
        view(ax, 45, 30);
        axis(ax, 'tight', 'equal');
        state.ct_alpha = 0.6;
        state.mri_alpha = 0.6;
        render_scene();
    end
    
    function render_scene()
        cla(ax);
        hold(ax, 'on');
        
        % Clear previous patch handles
        state.patch_ct = [];
        state.patch_mri = [];
        state.patch_ct_seg = {};
        state.patch_mri_seg = {};
        
        if state.show_segmentation || strcmp(state.view_mode, 'segmented')
            % Render segmented surfaces
            if state.show_ct && ~isempty(fv_ct_seg)
                for i = 1:length(fv_ct_seg)
                    if ~isempty(fv_ct_seg{i}) && ~isempty(fv_ct_seg{i}.vertices)
                        color_idx = mod(i-1, size(state.tissue_colors_ct, 1)) + 1;
                        state.patch_ct_seg{i} = patch(ax, fv_ct_seg{i}, ...
                            'FaceColor', state.tissue_colors_ct(color_idx, :), ...
                            'EdgeColor', 'none', 'FaceAlpha', state.ct_alpha * 0.8);
                    end
                end
            end
            
            if state.show_mri && ~isempty(fv_mri_seg)
                for i = 1:length(fv_mri_seg)
                    if ~isempty(fv_mri_seg{i}) && ~isempty(fv_mri_seg{i}.vertices)
                        color_idx = mod(i-1, size(state.tissue_colors_mri, 1)) + 1;
                        state.patch_mri_seg{i} = patch(ax, fv_mri_seg{i}, ...
                            'FaceColor', state.tissue_colors_mri(color_idx, :), ...
                            'EdgeColor', 'none', 'FaceAlpha', state.mri_alpha * 0.8);
                    end
                end
            end
        end
        
        if strcmp(state.view_mode, 'surface') || strcmp(state.view_mode, 'both')
            % Render original surfaces
            if state.show_ct && ~state.show_segmentation
                state.patch_ct = patch(ax, fv_ct, 'FaceColor', [0.9 0.3 0.3], ...
                                       'EdgeColor', 'none', 'FaceAlpha', state.ct_alpha);
            end
            
            if state.show_mri && ~state.show_segmentation
                state.patch_mri = patch(ax, fv_mri, 'FaceColor', [0.3 0.9 0.3], ...
                                        'EdgeColor', 'none', 'FaceAlpha', state.mri_alpha);
            end
        end
        
        if strcmp(state.view_mode, 'slices') || strcmp(state.view_mode, 'both')
            % Render orthogonal slices
            mid_x = round(size(ct_vol,2)/2);
            mid_y = round(size(ct_vol,1)/2);
            mid_z = round(size(ct_vol,3)/2);
            
            if state.show_ct
                if state.show_segmentation
                    slice(ax, ct_seg, mid_x, mid_y, mid_z);
                else
                    slice(ax, ct_vol, mid_x, mid_y, mid_z);
                end
            end
            if state.show_mri
                if state.show_segmentation
                    slice(ax, mri_seg, mid_x, [], []);
                else
                    slice(ax, mri_vol, mid_x, [], []);
                end
            end
            shading(ax, 'interp');
        end
        
        camlight(ax);
        lighting(ax, 'gouraud');
        axis(ax, 'tight', 'equal');
        grid(ax, 'on');
        xlabel(ax, 'X', 'Color', 'w');
        ylabel(ax, 'Y', 'Color', 'w');
        zlabel(ax, 'Z', 'Color', 'w');
        
        if state.show_segmentation
            title(ax, 'Real-Time 3D Medical Image Fusion - SEGMENTED VIEW', ...
                  'Color', [1 0.8 0], 'FontSize', 14, 'FontWeight', 'bold');
        else
            title(ax, 'Real-Time 3D Medical Image Fusion', 'Color', 'w', 'FontSize', 14);
        end
        
        hold(ax, 'off');
        rotate3d(ax, 'on');
    end
    
    function cleanup_and_close()
        stop(tmr);
        delete(tmr);
        delete(fig);
    end
end