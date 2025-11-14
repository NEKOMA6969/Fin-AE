function fea_gui()
    % fea_gui: Creates a self-contained GUI for 3D Frame/Beam FEA with visualization.
    %
    % Features:
    % - 3D part library (Wing, Fuselage) with realistic defaults
    % - Material selector
    % - Factor of Safety calculation
    % - Interactive deformation scaling slider
    % - Data probing tool to inspect nodes
    % - Expanded contour plot options (Disp X/Y/Z, Axial/Bending Stress)
    
    % --- Define Dark Theme Colors ---
    dark_bg = [0.25 0.25 0.25]; 
    light_text = [0.9 0.9 0.9];
    panel_bg = [0.2 0.2 0.2];
    
    % --- 1. Create the main figure window ---
    fig = figure('Name', 'FEA Analyzer', 'Position', [100, 100, 1400, 800], 'NumberTitle', 'off', 'MenuBar', 'none', 'Color', dark_bg);
    
    % --- Initialize UserData to store analysis results ---
    fig.UserData = struct(); 
    
    % --- 2. Create the Main 3D Viewport ---
    plot_ax = axes('Parent', fig, 'Position', [0.3, 0.05, 0.68, 0.9], 'Color', dark_bg);
    view(plot_ax, 3); axis(plot_ax, 'equal'); grid(plot_ax, 'on');
    set(plot_ax, 'XColor', light_text, 'YColor', light_text, 'ZColor', light_text);
    title(plot_ax, 'Select a Part and Run Analysis', 'Color', light_text, 'FontSize', 14);
    
    % --- 3. UI Panel for Inputs ---
    input_panel = uipanel('Title', 'Setup', 'FontSize', 12, ...
                          'Position', [0.02, 0.05, 0.26, 0.9], ...
                          'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    
    % --- Part, Material, and Plot Type Selection ---
    plot_type_list = {
        'Stress Contour (Von Mises)', ...
        'Axial Stress', ...
        'Bending Stress', ...
        'Displacement Mag Contour', ...
        'Displacement - X', ...
        'Displacement - Y', ...
        'Displacement - Z', ...
        'Elastic Strain Contour', ...
        'Strain Energy Density Contour'
    }; 
    part_list = {'Custom', 'Full Wing Structure (3D)', 'Fuselage Frame Section (3D)'}; 
    material_list = {'Aluminum', 'Steel', 'Titanium'};
    
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Select Part:', 'Position', [10, 680, 100, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_part_selector = uicontrol('Style', 'popupmenu', 'Parent', input_panel, 'String', part_list, 'Position', [120, 680, 230, 25], 'Callback', @part_select_callback);
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Select Material:', 'Position', [10, 650, 100, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_material_selector = uicontrol('Style', 'popupmenu', 'Parent', input_panel, 'String', material_list, 'Position', [120, 650, 230, 25], 'Callback', @material_select_callback);
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Plot Type:', 'Position', [10, 620, 100, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_plot_type_selector = uicontrol('Style', 'popupmenu', 'Parent', input_panel, 'String', plot_type_list, 'Position', [120, 620, 230, 25], 'Callback', @(~,~) update_plot(fig));
    
    % --- Default values ---
    default_E = '70e9'; default_yield = '276e6'; default_A = '0.001';
    default_I = '1e-7'; default_J = '2e-7'; default_h = '0.05'; default_scale_factor = '1';
    
    % --- Geometry Inputs ---
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Nodes [x y z]:', 'Position', [10, 590, 340, 20], 'HorizontalAlignment', 'left', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_nodes = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', '', 'Position', [10, 480, 340, 110], 'Max', 10, 'HorizontalAlignment', 'left');
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Elements [n1 n2]:', 'Position', [10, 450, 340, 20], 'HorizontalAlignment', 'left', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_elements = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', '', 'Position', [10, 340, 340, 110], 'Max', 10, 'HorizontalAlignment', 'left');
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Loads [Fx Fy Fz Mx My Mz]:', 'Position', [10, 310, 150, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_loads = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', '', 'Position', [170, 310, 180, 20], 'Max', 5);
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'BCs [dx dy dz rx ry rz]:', 'Position', [10, 280, 150, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_bcs = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', '', 'Position', [170, 280, 180, 20], 'Max', 5);
    
    % --- Material & Section Properties ---
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Young''s Modulus, E (Pa):', 'Position', [10, 250, 150, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_E = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', default_E, 'Position', [170, 250, 180, 20]);
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Yield Strength (Pa):', 'Position', [10, 220, 150, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_yield = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', default_yield, 'Position', [170, 220, 180, 20]);
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'A (m^2):', 'Position', [10, 190, 150, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_A = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', default_A, 'Position', [170, 190, 180, 20]);
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'I (m^4):', 'Position', [10, 160, 150, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_I = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', default_I, 'Position', [170, 160, 180, 20]);
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'J (m^4):', 'Position', [10, 130, 150, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_J = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', default_J, 'Position', [170, 130, 180, 20]);
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'h (m):', 'Position', [10, 100, 150, 20], 'HorizontalAlignment', 'right', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_h = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', default_h, 'Position', [170, 100, 180, 20]);
    
    % --- Deformation Scale Slider ---
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Deformation Scale:', 'Position', [10, 70, 100, 20], 'HorizontalAlignment', 'left', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_scale_slider = uicontrol('Style', 'slider', 'Parent', input_panel, 'Position', [120, 70, 180, 20], ...
        'Min', 0, 'Max', 100, 'Value', str2double(default_scale_factor), 'Callback', @scale_slider_callback);
    h_scale_edit = uicontrol('Style', 'edit', 'Parent', input_panel, 'String', default_scale_factor, 'Position', [305, 70, 45, 20], 'Callback', @scale_edit_callback);
    
    % --- Probe Tool Toggle ---
    uicontrol('Style', 'togglebutton', 'String', 'Probe', 'Position', [10, 10, 80, 50], ...
        'Parent', input_panel, 'FontSize', 12, 'FontWeight', 'bold', 'Callback', @toggle_probe_callback, ...
        'BackgroundColor', [0.8 0.8 0.2], 'ForegroundColor', [0 0 0]);
        
    % --- Analyze Button ---
    uicontrol('Style', 'pushbutton', 'String', 'Run Analysis', 'Position', [100, 10, 100, 50], ...
        'Parent', input_panel, 'FontSize', 14, 'FontWeight', 'bold', 'Callback', @run_analysis_callback, ...
        'BackgroundColor', [0.2 0.6 1.0], 'ForegroundColor', [1 1 1]);
    
    % --- FOS Display ---
    uicontrol('Style', 'text', 'Parent', input_panel, 'String', 'Factor of Safety:', 'FontSize', 10, 'Position', [210, 35, 100, 25], 'HorizontalAlignment', 'center', 'BackgroundColor', panel_bg, 'ForegroundColor', light_text);
    h_fos_display = uicontrol('Style', 'text', 'Parent', input_panel, 'String', '-', 'FontSize', 14, 'FontWeight', 'bold', 'BackgroundColor', [0.8 0.8 0.8], 'Position', [310, 35, 40, 25]);
    
    
    % --- Callbacks ---
    
    % --- --- MODIFIED --- part_select_callback ---
    % This now sets realistic default stiffness for each part
    function part_select_callback(source, ~)
        val = get(source, 'Value');
        selected_string = source.String{val}; 
        switch selected_string
            case 'Custom'
                set(h_nodes, 'String', ''); set(h_elements, 'String', ''); set(h_loads, 'String', ''); set(h_bcs, 'String', '');
                % --- RESET TO DEFAULTS ---
                set(h_A, 'String', default_A);
                set(h_I, 'String', default_I);
                set(h_J, 'String', default_J);
                set(h_h, 'String', default_h);
                return; % Keep 'return' for 'Custom'
            case 'Full Wing Structure (3D)'
                [nodes, elements, loads, bcs] = get_full_wing_data();
                % --- SET REALISTIC WING PROPERTIES ---
                set(h_A, 'String', '0.005');
                set(h_I, 'String', '1e-5');
                set(h_J, 'String', '2e-5');
                set(h_h, 'String', '0.1');
            case 'Fuselage Frame Section (3D)'
                [nodes, elements, loads, bcs] = get_fuselage_data();
                % --- SET REALISTIC FUSELAGE PROPERTIES ---
                set(h_A, 'String', '0.002');
                set(h_I, 'String', '5e-6');
                set(h_J, 'String', '1e-5');
                set(h_h, 'String', '0.08');
        end
        % --- This runs for Wing and Fuselage ---
        set(h_nodes, 'String', mat2str(nodes, 4)); set(h_elements, 'String', mat2str(elements)); set(h_loads, 'String', mat2str(loads)); set(h_bcs, 'String', mat2str(bcs));
        % --- Reset scale factor only ---
        set(h_scale_edit, 'String', default_scale_factor); 
        set(h_scale_slider, 'Value', str2double(default_scale_factor));
    end

    function material_select_callback(~, ~)
        val = get(h_material_selector, 'Value');
        switch val, case 1, [E, YS] = deal('70e9', '276e6'); case 2, [E, YS] = deal('200e9', '250e6'); case 3, [E, YS] = deal('114e9', '830e6'); end
        set(h_E, 'String', E); set(h_yield, 'String', YS);
    end
    
    % --- Slider/Editbox Callbacks ---
    function scale_slider_callback(source, ~)
        val = get(source, 'Value');
        set(h_scale_edit, 'String', num2str(val, '%.2f'));
        update_plot(fig); % Update plot without re-running FEA
    end
    function scale_edit_callback(source, ~)
        val = str2double(get(source, 'String'));
        if isempty(val) || isnan(val), val = str2double(default_scale_factor); end
        min_val = get(h_scale_slider, 'Min');
        max_val = get(h_scale_slider, 'Max');
        val = max(min_val, min(max_val, val));
        
        set(h_scale_slider, 'Value', val);
        set(h_scale_edit, 'String', num2str(val, '%.2f'));
        update_plot(fig); % Update plot without re-running FEA
    end

    % --- Probe Tool Callback ---
    function toggle_probe_callback(source, ~)
        dcm_obj = datacursormode(fig);
        if get(source, 'Value') == 1 % Toggled on
            set(dcm_obj, 'Enable', 'on', 'UpdateFcn', @probe_update_fcn);
            set(source, 'String', 'Probe ON', 'BackgroundColor', [0.8 0.2 0.2]);
        else % Toggled off
            set(dcm_obj, 'Enable', 'off');
            set(source, 'String', 'Probe', 'BackgroundColor', [0.8 0.8 0.2]);
        end
    end

    % --- Data Cursor Update Function ---
    function txt = probe_update_fcn(~, event_obj)
        data = fig.UserData;
        if isempty(data) || ~isfield(data, 'nodes'), txt = 'Run analysis first.'; return; end
        
        pos = event_obj.Position; % Clicked [x,y,z]
        
        scale_factor = str2double(get(h_scale_edit, 'String'));
        deformed_nodes = data.nodes + scale_factor * data.disps_xyz;
        
        distances = vecnorm(deformed_nodes - pos, 2, 2);
        [~, node_idx] = min(distances);
        
        txt = {
            sprintf('--- Node: %d ---', node_idx), ...
            sprintf('Disp Mag: %.3e m', data.node_disp_mags(node_idx)), ...
            sprintf('Disp X: %.3e m', data.disps_xyz(node_idx, 1)), ...
            sprintf('Disp Y: %.3e m', data.disps_xyz(node_idx, 2)), ...
            sprintf('Disp Z: %.3e m', data.disps_xyz(node_idx, 3)), ...
            sprintf('Von Mises: %.3e Pa', data.node_avg_stress(node_idx)), ...
            sprintf('Axial Stress: %.3e Pa', data.node_avg_axial(node_idx)), ...
            sprintf('Bending Stress: %.3e Pa', data.node_avg_bending(node_idx)), ...
            sprintf('Strain: %.3e', data.node_avg_strain(node_idx))
        };
    end
    
    % --- Analysis Callback ---
    function run_analysis_callback(~, ~)
        try
            % --- 1. Get All Inputs ---
            nodes_val = str2num(get(h_nodes, 'String')); elements_val = str2num(get(h_elements, 'String'));
            loads_val = str2num(get(h_loads, 'String')); bcs_val = str2num(get(h_bcs, 'String'));
            props.E = str2double(get(h_E, 'String')); if isempty(props.E) || isnan(props.E), props.E = str2double(default_E); set(h_E, 'String', default_E); end
            yield_strength = str2double(get(h_yield, 'String')); if isempty(yield_strength) || isnan(yield_strength), yield_strength = str2double(default_yield); set(h_yield, 'String', default_yield); end
            props.A = str2double(get(h_A, 'String')); if isempty(props.A) || isnan(props.A), props.A = str2double(default_A); set(h_A, 'String', default_A); end
            props.I = str2double(get(h_I, 'String')); if isempty(props.I) || isnan(props.I), props.I = str2double(default_I); set(h_I, 'String', default_I); end
            props.J = str2double(get(h_J, 'String')); if isempty(props.J) || isnan(props.J), props.J = str2double(default_J); set(h_J, 'String', default_J); end
            props.h = str2double(get(h_h, 'String')); if isempty(props.h) || isnan(props.h), props.h = str2double(default_h); set(h_h, 'String', default_h); end
            
            % --- 2. Run FEA Core ---
            [displacements, forces] = fea_analysis_3d_frame(nodes_val, elements_val, props, loads_val, bcs_val);
            
            % --- 3. Calculate All Stresses & FOS ---
            [elem_von_mises, max_stress, elem_axial, elem_bending] = ...
                calculate_and_display_fos(elements_val, forces, props, yield_strength);
            
            % --- 4. Process ALL Plotting Data ---
            data.nodes = nodes_val;
            data.elements = elements_val;
            data.yield_strength = yield_strength;
            data.E = props.E;
            
            data.disps_xyz = [displacements(1:6:end), displacements(2:6:end), displacements(3:6:end)];
            data.node_disp_mags = vecnorm(data.disps_xyz, 2, 2);
            
            data.node_avg_stress = get_nodal_avg_from_elements(nodes_val, elements_val, elem_von_mises);
            data.node_avg_axial = get_nodal_avg_from_elements(nodes_val, elements_val, elem_axial);
            data.node_avg_bending = get_nodal_avg_from_elements(nodes_val, elements_val, elem_bending);
            
            elem_strain = elem_von_mises / props.E; 
            data.node_avg_strain = get_nodal_avg_from_elements(nodes_val, elements_val, elem_strain);
            
            elem_sed = (elem_von_mises.^2) / (2 * props.E);
            data.node_avg_sed = get_nodal_avg_from_elements(nodes_val, elements_val, elem_sed);
            
            % --- 5. Store All Results in Figure ---
            fig.UserData = data;
            
            % --- 6. Call Update_Plot to Draw ---
            update_plot(fig);
            
        catch ME, errordlg(['An error occurred during analysis: ' ME.message], 'Analysis Error'); end
    end
    
    % --- Central Plotting Function ---
    function update_plot(fig)
        data = fig.UserData;
        if isempty(data) || ~isfield(data, 'nodes'), return; end
        
        scale_factor = get(h_scale_slider, 'Value');
        plot_type = h_plot_type_selector.String{h_plot_type_selector.Value};
        
        deformed_nodes = data.nodes + scale_factor * data.disps_xyz;
        
        node_colors = []; cbar_label = ''; plot_limit = [];
        
        switch plot_type
            case 'Stress Contour (Von Mises)'
                node_colors = data.node_avg_stress;
                cbar_label = 'Stress (Pa)';
                plot_limit = [0, data.yield_strength]; 
            case 'Axial Stress'
                node_colors = data.node_avg_axial;
                cbar_label = 'Axial Stress (Pa)';
                max_abs = max(abs(node_colors));
                plot_limit = [-max_abs, max_abs]; 
            case 'Bending Stress'
                node_colors = data.node_avg_bending;
                cbar_label = 'Bending Stress (Pa)';
                plot_limit = [0, max(node_colors)]; 
            case 'Displacement Mag Contour'
                node_colors = data.node_disp_mags;
                cbar_label = 'Displacement (m)';
                plot_limit = [0, max(node_colors)];
            case 'Displacement - X'
                node_colors = data.disps_xyz(:, 1);
                cbar_label = 'Displacement-X (m)';
                max_abs = max(abs(node_colors));
                plot_limit = [-max_abs, max_abs]; 
            case 'Displacement - Y'
                node_colors = data.disps_xyz(:, 2);
                cbar_label = 'Displacement-Y (m)';
                max_abs = max(abs(node_colors));
                plot_limit = [-max_abs, max_abs]; 
            case 'Displacement - Z'
                node_colors = data.disps_xyz(:, 3);
                cbar_label = 'Displacement-Z (m)';
                max_abs = max(abs(node_colors));
                plot_limit = [-max_abs, max_abs]; 
            case 'Elastic Strain Contour'
                node_colors = data.node_avg_strain;
                cbar_label = 'Elastic Strain (m/m)';
                plot_limit = [0, data.yield_strength / data.E];
            case 'Strain Energy Density Contour'
                node_colors = data.node_avg_sed;
                cbar_label = 'Strain Energy Density (J/m^3)';
                plot_limit = [0, (data.yield_strength^2) / (2 * data.E)];
        end
        
        % Clean up any potential NaNs from a bad solve
        if any(isnan(node_colors))
            node_colors(isnan(node_colors)) = 0;
        end
        if any(isnan(plot_limit))
            plot_limit = [0 1];
        end

        plot_wireframe_structure(plot_ax, data.nodes, deformed_nodes, data.elements, node_colors, cbar_label, plot_limit);
        
        % Set title
        max_val = max(node_colors);
        min_val = min(node_colors);
        if abs(min_val) > max_val
            title(plot_ax, sprintf('%s (Min: %.2e, Max: %.2e)', cbar_label, min_val, max_val), 'Color', light_text);
        else
            title(plot_ax, sprintf('%s (Max: %.2e)', cbar_label, max_val), 'Color', light_text);
        end
    end

    
    % --- FOS Function ---
    function [elem_von_mises, max_stress, elem_axial, elem_bending] = calculate_and_display_fos(elements, forces, props, yield_strength)
        num_elements = size(elements, 1); 
        elem_von_mises = zeros(num_elements, 2);
        elem_axial = zeros(num_elements, 2);
        elem_bending = zeros(num_elements, 2);
        
        for i = 1:num_elements
            axial1 = -forces(i,1)/props.A; 
            axial2 = forces(i,7)/props.A;
            elem_axial(i, 1) = axial1;
            elem_axial(i, 2) = axial2;
            
            bend1 = sqrt((forces(i,5)*props.h/2/props.I)^2 + (forces(i,6)*props.h/2/props.I)^2);
            bend2 = sqrt((-forces(i,11)*props.h/2/props.I)^2 + (-forces(i,12)*props.h/2/props.I)^2);
            elem_bending(i, 1) = bend1;
            elem_bending(i, 2) = bend2;
            
            elem_von_mises(i, 1) = abs(axial1) + bend1; 
            elem_von_mises(i, 2) = abs(axial2) + bend2;
        end
        
        max_stress = max(elem_von_mises(:)); 
        
        if isempty(max_stress) || max_stress==0 || isnan(max_stress), fos=inf; else, fos=yield_strength/max_stress; end
        set(h_fos_display, 'String', sprintf('%.2f', fos));
        if fos<=1, set(h_fos_display,'BackgroundColor',[1 0.6 0.6]); elseif fos<=1.5, set(h_fos_display,'BackgroundColor',[1 1 0.6]); else, set(h_fos_display,'BackgroundColor',[0.6 1 0.6]); end
    end
    
    function node_avg_vals = get_nodal_avg_from_elements(nodes, elements, elem_vals)
        node_val_map = containers.Map('KeyType','double','ValueType','any');
        for i=1:size(elements,1)
            n1 = elements(i,1); n2 = elements(i,2); v1 = elem_vals(i,1); v2 = elem_vals(i,2);
            if isKey(node_val_map, n1), node_val_map(n1) = [node_val_map(n1), v1]; else, node_val_map(n1) = v1; end
            if isKey(node_val_map, n2), node_val_map(n2) = [node_val_map(n2), v2]; else, node_val_map(n2) = v2; end
        end
        node_avg_vals = zeros(size(nodes,1), 1);
        for i = 1:size(nodes,1), if isKey(node_val_map, i), node_avg_vals(i) = mean(node_val_map(i)); end, end
    end
    
    % --- Plotting Function ---
    function plot_wireframe_structure(ax, original_nodes, deformed_nodes, elements, node_colors, cbar_label, caxis_lims)
        cla(ax); hold(ax, 'on'); view(ax, 3); 
        
        for i = 1:size(elements, 1)
            n1_idx = elements(i, 1); n2_idx = elements(i, 2);
            line(ax, [original_nodes(n1_idx,1), original_nodes(n2_idx,1)],...
                     [original_nodes(n1_idx,2), original_nodes(n2_idx,2)],...
                     [original_nodes(n1_idx,3), original_nodes(n2_idx,3)], 'Color', [0.2 0.2 0.5], 'LineWidth', 1.5); 
        end
        
        X = [deformed_nodes(elements(:,1), 1), deformed_nodes(elements(:,2), 1)]';
        Y = [deformed_nodes(elements(:,1), 2), deformed_nodes(elements(:,2), 2)]';
        Z = [deformed_nodes(elements(:,1), 3), deformed_nodes(elements(:,2), 3)]';
        C = [node_colors(elements(:,1)), node_colors(elements(:,2))]';
        
        surface(ax, X, Y, Z, C, 'facecol', 'no', 'edgecol', 'interp', 'linew', 2); 
        
        finalize_plot(ax, cbar_label, caxis_lims);
    end

    function finalize_plot(ax, cbar_label, caxis_lims)
        hold(ax, 'off'); axis(ax, 'equal'); 
        axis(ax, 'on'); grid(ax, 'on'); 
        
        set(ax, 'Color', dark_bg, 'XColor', light_text, 'YColor', light_text, 'ZColor', light_text);
        ax.GridColor = [0.4 0.4 0.4];
        camlight(ax, 'headlight'); lighting(ax, 'gouraud'); material(ax, 'dull'); rotate3d(ax, 'on');
        
        if isempty(caxis_lims)
            caxis_lims = [0 1];
        elseif numel(caxis_lims) == 1 
            caxis_lims = [0, caxis_lims];
        end
        
        if caxis_lims(1) < 0
            colormap(ax, 'coolwarm');
        else
            colormap(ax, 'jet');
        end
        
        c = colorbar(ax, 'Location', 'southoutside', 'Color', light_text);
        c.Label.String = cbar_label;
        
        if caxis_lims(1) == caxis_lims(2)
            caxis_lims(2) = caxis_lims(1) + 1;
        end
        
        caxis(ax, caxis_lims);
    end
    
    % --- Set initial defaults ---
    set(h_part_selector, 'Value', 2);
    part_select_callback(h_part_selector);
    material_select_callback(h_material_selector);

% --- NESTED HELPER FUNCTIONS START HERE ---
function [span, sweep_deg, root_chord, tip_chord, num_nodes_per_rib, num_ribs] = get_wing_generation_params()
    span = 15; sweep_deg = 25; root_chord = 2.0; tip_chord = 0.8; 
    [~, ~, ~, num_nodes_per_rib] = generate_airfoil_profile(1, 15);
    num_ribs = 8;
end

function [nodes, elements, loads, bcs] = get_full_wing_data()
    [span, sweep_deg, root_chord, tip_chord, ~, num_ribs] = get_wing_generation_params();
    nodes = []; elements = [];
    for i = 1:num_ribs
        rib_pos=(i-1)/(num_ribs-1); current_span=rib_pos*span; current_chord=root_chord+(tip_chord-root_chord)*rib_pos;
        x_offset=current_span*tand(sweep_deg); [airfoil_nodes, ~, ~, num_nodes_per_rib]=generate_airfoil_profile(current_chord, 15);
        airfoil_nodes(:,1)=airfoil_nodes(:,1)+x_offset; airfoil_nodes(:,2)=airfoil_nodes(:,2)+current_span;
        base_node_idx=size(nodes,1); nodes=[nodes; airfoil_nodes];
        rib_elems=[(1:num_nodes_per_rib-1)',(2:num_nodes_per_rib)']+base_node_idx; rib_elems=[rib_elems;[num_nodes_per_rib,1]+base_node_idx];
        elements=[elements; rib_elems];
    end
    num_nodes_per_rib=size(airfoil_nodes,1);
    for i=1:num_ribs-1
        base1=(i-1)*num_nodes_per_rib; base2=i*num_nodes_per_rib;
        spars=[(1:num_nodes_per_rib)'+base1, (1:num_nodes_per_rib)'+base2]; elements=[elements; spars];
    end
    num_nodes=size(nodes,1); loads=zeros(num_nodes,6);
    tip_nodes_start_idx=(num_ribs-1)*num_nodes_per_rib+1;
    
    % --- Upward lift force ---
    loads(tip_nodes_start_idx:end,3) = 50000 / (num_nodes-tip_nodes_start_idx+1);
    
    bcs=zeros(num_nodes,6); bcs(1:num_nodes_per_rib,:)=1;
end

function [nodes, elements, loads, bcs] = get_fuselage_data()
    radius = 2; height = 5; num_frames = 4; num_stringers = 16;
    [nodes, elements] = deal([]);
    
    for i = 1:num_frames
        x_pos = (i-1) * height/(num_frames-1); theta = (0:360/num_stringers:360-1e-9)';
        frame_nodes = [repmat(x_pos,num_stringers,1), radius*cosd(theta), radius*sind(theta)];
        base_idx = size(nodes,1); nodes = [nodes; frame_nodes];
        frame_elems = [(1:num_stringers)', [2:num_stringers,1]'] + base_idx; elements = [elements; frame_elems];
    end
    for i = 1:num_frames-1, base1 = (i-1)*num_stringers; base2 = i*num_stringers; stringers = [(1:num_stringers)'+base1, (1:num_stringers)'+base2]; elements = [elements; stringers]; end
    floor_base_idx = size(nodes, 1);
    floor_nodes = [];
    num_floor_beams = 5;
    y_floor = linspace(-radius*0.9, radius*0.9, num_floor_beams);
    for i = 1:num_frames
        x_pos = (i-1) * height/(num_frames-1);
        floor_nodes = [floor_nodes; [repmat(x_pos, num_floor_beams, 1), y_floor', zeros(num_floor_beams, 1)]];
    end
    nodes = [nodes; floor_nodes];
    
    for i = 1:num_frames, base = floor_base_idx + (i-1)*num_floor_beams; elements = [elements; [ (base+1:base+num_floor_beams-1)', (base+2:base+num_floor_beams)'] ]; end
    for i = 1:num_frames-1, base1 = floor_base_idx + (i-1)*num_floor_beams; base2 = floor_base_idx + i*num_floor_beams; elements = [elements; [ (base1+1:base1+num_floor_beams)', (base2+1:base2+num_floor_beams)'] ]; end
    for i = 1:num_frames
        frame_base = (i-1)*num_stringers; floor_base = floor_base_idx + (i-1)*num_floor_beams;
        elements = [elements; [frame_base + 1, floor_base + num_floor_beams]; [frame_base + num_stringers/2 + 1, floor_base + 1]];
    end
    
    num_nodes = size(nodes,1);
    loads = zeros(num_nodes, 6);
    loads(floor_base_idx+1:end, 3) = -10000 / size(floor_nodes,1); % Apply load to floor
    
    bcs = zeros(num_nodes, 6);
    bcs(1:num_stringers, :) = 1; % Fix first frame
    bcs( (num_stringers*(num_frames-1)+1):num_stringers*num_frames, :) = 1; % Fix last frame
end

function [airfoil_nodes, num_upper, num_lower, total_nodes] = generate_airfoil_profile(chord, num_points_half)
    m=0.02; p=0.4; t=0.12; c=chord; x=linspace(0,c,num_points_half)';
    yt=5*t*c*(0.2969*sqrt(x/c)-0.1260*(x/c)-0.3516*(x/c).^2+0.2843*(x/c).^3-0.1015*(x/c).^4);
    yc=zeros(size(x)); yc(x<p*c)=m*x(x<p*c)/p^2.*(2*p-x(x<p*c)/c);
    yc(x>=p*c)=m*(c-x(x>=p*c))/(1-p)^2.*(1+x(x>=p*c)/c-2*p);
    theta=atan(gradient(yc,x)); xu=x-yt.*sin(theta); xl=x+yt.*sin(theta); yu=yc+yt.*cos(theta); yl=yc-yt.*cos(theta);
    nodes_upper=[xu,zeros(size(xu)),yu]; nodes_lower=flipud([xl(1:end-1),zeros(size(xl(1:end-1))),yl(1:end-1)]);
    airfoil_nodes=[nodes_upper;nodes_lower]; num_upper=length(xu); num_lower=size(nodes_lower,1); total_nodes=size(airfoil_nodes,1);
end

function [displacements, element_forces] = fea_analysis_3d_frame(nodes, elements, props, loads, bcs)
    num_nodes=size(nodes,1); num_dof=6*num_nodes; K=spalloc(num_dof,num_dof,num_dof*12); G=props.E/(2*(1+0.3));
    for i=1:size(elements,1)
        n1=elements(i,1); n2=elements(i,2); p1=nodes(n1,:); p2=nodes(n2,:); L=norm(p2-p1); if L<1e-9, continue; end
        k_local=get_local_stiffness(props.E,G,props.A,props.I,props.J,L); T=get_transformation_matrix(p1,p2);
        k_global=T'*k_local*T; dof=[6*n1-5:6*n1, 6*n2-5:6*n2]; K(dof,dof)=K(dof,dof)+k_global;
    end
    F=reshape(loads',num_dof,1); fixed=find(reshape(bcs',[],1)); free=setdiff(1:num_dof,fixed);
    U=zeros(num_dof,1); warning('off','MATLAB:nearlySingularMatrix');
    
    % --- Replaced lsqminnorm with backslash \ ---
    U(free) = K(free,free) \ F(free);
    
    warning('on','MATLAB:nearlySingularMatrix');
    displacements=U; element_forces=zeros(size(elements,1),12);
    for i=1:size(elements,1)
        n1=elements(i,1); n2=elements(i,2); p1=nodes(n1,:); p2=nodes(n2,:); L=norm(p2-p1); if L<1e-9, continue; end
        dof=[6*n1-5:6*n1, 6*n2-5:6*n2]; T=get_transformation_matrix(p1,p2);
        k_local=get_local_stiffness(props.E,G,props.A,props.I,props.J,L);
        element_forces(i,:)=(k_local*T*displacements(dof))';
    end
end

function k = get_local_stiffness(E, G, A, I, J, L)
    k=zeros(12); EA_L=E*A/L; GJ_L=G*J/L; EIz_L3=12*E*I/L^3; EIz_L2=6*E*I/L^2; EIz_L=4*E*I/L; EIz_L2_2=2*E*I/L;
    k(1,1)=EA_L; k(1,7)=-EA_L; k(7,1)=-EA_L; k(7,7)=EA_L;
    k(2,2)=EIz_L3; k(2,6)=EIz_L2; k(2,8)=-EIz_L3; k(2,12)=EIz_L2;
    k(6,2)=EIz_L2; k(6,6)=EIz_L; k(6,8)=-EIz_L2; k(6,12)=EIz_L2_2;
    k(8,2)=-EIz_L3; k(8,6)=-EIz_L2; k(8,8)=EIz_L3; k(8,12)=-EIz_L2;
    k(12,2)=EIz_L2; k(12,6)=EIz_L2_2; k(12,8)=-EIz_L2; k(12,12)=EIz_L;
    k(3,3)=EIz_L3; k(3,5)=-EIz_L2; k(3,9)=-EIz_L3; k(3,11)=-EIz_L2;
    k(5,3)=-EIz_L2; k(5,5)=EIz_L; k(5,9)=EIz_L2; k(5,11)=EIz_L2_2;
    k(9,3)=-EIz_L3; k(9,5)=EIz_L2; k(9,9)=EIz_L3; k(9,11)=EIz_L2;
    k(11,3)=-EIz_L2; k(11,5)=EIz_L2_2; k(11,9)=EIz_L2; k(11,11)=EIz_L;
    k(4,4)=GJ_L; k(4,10)=-GJ_L; k(10,4)=-GJ_L; k(10,10)=GJ_L;
end

function T = get_transformation_matrix(p1, p2)
    L=norm(p2-p1); R=zeros(3);
    if L<1e-9, R=eye(3); else
        R(1,:)=(p2-p1)/L;
        if abs(R(1,1))<1e-6&&abs(R(1,2))<1e-6, R(2,:)=[0 1 0]; else, R(2,:)=cross([0 0 1],R(1,:)); end
        R(2,:)=R(2,:)/norm(R(2,:)); R(3,:)=cross(R(1,:),R(2,:));
    end
    T_node=[R,zeros(3,3);zeros(3,3),R]; T=blkdiag(T_node,T_node);
end

end % --- END OF MAIN fea_gui FUNCTION ---