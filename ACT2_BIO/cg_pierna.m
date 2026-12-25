function cg_pierna
    % 1. CREACIÓN DE LA VENTANA
    fig = uifigure('Name', 'Cálculo CG - Pierna (Presiona "R" para Reset)', ...
        'Position', [100 100 950 650]);
    
    % Detectar pulsación de teclas para el Reset
    fig.WindowKeyPressFcn = @keyPressHandler;

    % Layout principal
    grid = uigridlayout(fig, [1, 2]);
    grid.ColumnWidth = {'1x', 450}; 

    % --- EJE DE GRÁFICO ---
    ax = uiaxes(grid);
    ax.Title.String = 'Diagrama de la Pierna y CG';
    ax.XLabel.String = 'Distancia X (cm)';
    ax.YLabel.String = 'Distancia Y (cm)';
    ax.XLim = [0 75];
    ax.YLim = [0 75];
    ax.XGrid = 'on';
    ax.YGrid = 'on';
    
    % --- PANEL DE CONTROLES ---
    panelControles = uipanel(grid);
    panelControles.Title = 'Ajuste de Coordenadas';
    panelControles.Scrollable = 'on';
    
    controlGrid = uigridlayout(panelControles, [8, 1]); 
    controlGrid.RowHeight = {'fit', 'fit', 'fit', 'fit', 'fit', 'fit', 'fit', '1x'};

    % --- CONFIGURACIÓN DE DATOS ---
    % 1. Pesos
    W = [10.6, 4.6, 1.7]; 
    
    % 2. Valores Iniciales (Default)
    defaults.x = [17.3, 42.5, 45.0];
    defaults.y = [51.3, 32.8, 3.3];
    
    % 3. Límites (Min, Max) para cada segmento
    limitsData = {
        {[0 40],  [40 70]};  % 1. Muslo 
        {[20 60], [10 55]};  % 2. Pierna
        {[30 70], [0 20]}    % 3. Pie
    };
    
    % Variables de estado actuales
    vals.x = defaults.x;
    vals.y = defaults.y;
    
    % Variables para el reset
    uiHandles.slidersX = gobjects(1,3);
    uiHandles.fieldsX  = gobjects(1,3);
    uiHandles.slidersY = gobjects(1,3);
    uiHandles.fieldsY  = gobjects(1,3);

    % --- ELEMENTOS GRÁFICOS ---
    hold(ax, 'on');
    hLine = plot(ax, vals.x, vals.y, '--k', 'LineWidth', 1.5); 
    hPoints = scatter(ax, vals.x, vals.y, 100, 'b', 'filled', 'DisplayName', 'Segmentos');
    hCG = scatter(ax, 0, 0, 200, 'r', 'filled', 'p', 'DisplayName', 'CG Total');
    
    lblResult = uilabel(controlGrid);
    lblResult.FontWeight = 'bold';
    lblResult.FontSize = 14;
    lblResult.HorizontalAlignment = 'center';
    lblResult.Text = 'Iniciando...';
    
    legend(ax, 'Conexión', 'Partes', 'CG Total', 'Location', 'northeast');
    
    % --- GENERAR CONTROLES ---
    nombres = {'Muslo', 'Pierna', 'Pie'};
    for i = 1:3
        createControlGroup(controlGrid, sprintf('%d. %s (W=%.1f%%)', i, nombres{i}, W(i)), i);
    end
    
    lblResult.Layout.Row = 7;
    recalculate(); 

    % --------------------------------------------------------------------
    % FUNCIONES AUXILIARES Y CALLBACKS
    % --------------------------------------------------------------------

    function createControlGroup(parentGrid, title, idx)
        p = uipanel(parentGrid);
        p.Title = title;
        p_layout = uigridlayout(p, [2, 3]); 
        p_layout.ColumnWidth = {'fit', '1x', 70}; 
        p_layout.RowHeight = {'fit', 'fit'};

        % Extraer límites específicos para este segmento
        limsX = limitsData{idx}{1};
        limsY = limitsData{idx}{2};

        % --- CONTROL X ---
        uilabel(p_layout, 'Text', 'X (cm):');
        sldX = uislider(p_layout, 'Limits', limsX);
        sldX.Value = vals.x(idx);
        
        numX = uieditfield(p_layout, 'numeric', 'Limits', limsX);
        numX.Value = vals.x(idx);
        numX.ValueDisplayFormat = '%.2f';
        numX.RoundFractionalValues = 'off';
        
        % Referencias para el Reset
        uiHandles.slidersX(idx) = sldX;
        uiHandles.fieldsX(idx) = numX;
        
        % Callbacks
        sldX.ValueChangedFcn = @(src, e) syncControls(idx, 'x', src.Value, numX, sldX);
        numX.ValueChangedFcn = @(src, e) syncControls(idx, 'x', src.Value, numX, sldX);

        % --- CONTROL Y ---
        uilabel(p_layout, 'Text', 'Y (cm):');
        sldY = uislider(p_layout, 'Limits', limsY);
        sldY.Value = vals.y(idx);
        
        numY = uieditfield(p_layout, 'numeric', 'Limits', limsY);
        numY.Value = vals.y(idx);
        numY.ValueDisplayFormat = '%.2f';
        numY.RoundFractionalValues = 'off';
        
        % Guardar referencias para el Reset
        uiHandles.slidersY(idx) = sldY;
        uiHandles.fieldsY(idx) = numY;
        
        % Callbacks
        sldY.ValueChangedFcn = @(src, e) syncControls(idx, 'y', src.Value, numY, sldY);
        numY.ValueChangedFcn = @(src, e) syncControls(idx, 'y', src.Value, numY, sldY);
    end

    % --- SINCRONIZACIÓN ---
    function syncControls(idx, axisType, value, numFieldObj, sliderObj)
        numFieldObj.Value = value;
        sliderObj.Value = value;
        
        if strcmp(axisType, 'x')
            vals.x(idx) = value;
        else
            vals.y(idx) = value;
        end
        recalculate();
    end

    % --- CÁLCULO MATEMÁTICO ---
    function recalculate()
        % Cálculo centro de masa
        totalW = sum(W);
        X_cg = sum(vals.x .* W) / totalW;
        Y_cg = sum(vals.y .* W) / totalW;
        
        % Actualizar Gráficos
        hLine.XData = vals.x;
        hLine.YData = vals.y;
        hPoints.XData = vals.x;
        hPoints.YData = vals.y;
        hCG.XData = X_cg;
        hCG.YData = Y_cg;
        
        lblResult.Text = sprintf(['CG TOTAL:\n' ...
                                  'X = %.2f cm\n' ...
                                  'Y = %.2f cm'], X_cg, Y_cg);
    end

    % --- FUNCIÓN DE RESET ---
    function keyPressHandler(~, event)
        if strcmpi(event.Key, 'r') % Detecta 'r'
            
            % 1. Restaurar valores internos a default
            vals.x = defaults.x;
            vals.y = defaults.y;
            
            % 2. Actualizar visualmente todos los controles
            for k = 1:3
                uiHandles.slidersX(k).Value = vals.x(k);
                uiHandles.fieldsX(k).Value  = vals.x(k);
                uiHandles.slidersY(k).Value = vals.y(k);
                uiHandles.fieldsY(k).Value  = vals.y(k);
            end
            
            % 3. Recalcular gráfica
            recalculate();
            
            % Feedback visual 
            fig.Name = 'Valores Restaurados a Default!';
            pause(0.5);
            fig.Name = 'Cálculo CG - Pierna (Presiona "R" para Reset)';
        end
    end

end