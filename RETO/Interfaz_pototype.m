function interfaz_prototype()
    % --- CONFIGURACIÓN ---
    puertoCOM = 'COM3';  
    baudRate = 115200;
    
    modo_simulacion = false; 

    % --- 1. CREACIÓN DE LA VENTANA ---
    fig = uifigure('Name', 'Monitor Híbrido ESP32', ...
        'Position', [100 100 700 450], ...
        'Color', [0.95 0.95 0.95], ...
        'CloseRequestFcn', @(src, event) cerrarApp(src));

    % Título Principal
    uilabel(fig, 'Text', 'MONITOR ANALÓGICO & DIGITAL', ...
        'Position', [200, 410, 300, 30], ...
        'FontSize', 18, 'FontWeight', 'bold', ...
        'FontColor', [0 0.45 0.74]);

    % --- 2. SECCIÓN DIGITAL (Lámpara) ---
    pnlDig = uipanel(fig, 'Title', 'Sensor Digital', ...
        'Position', [20, 250, 180, 140], ...
        'FontSize', 14, 'FontWeight', 'bold');
    
    % La Lámpara (Componente uilamp)
    lampDigital = uilamp(pnlDig, ...
        'Position', [65, 50, 50, 50], ...
        'Color', [0.8 0.8 0.8]); % Gris inicial (Apagado)
    
    lblLamp = uilabel(pnlDig, 'Text', 'ESTADO: OFF', ...
        'Position', [10, 20, 160, 20], ...
        'HorizontalAlignment', 'center', ...
        'FontWeight', 'bold');

    % --- 3. SECCIÓN ANALÓGICA (Texto y Gráfica) ---
    pnlAna = uipanel(fig, 'Title', 'Sensor Analógico', ...
        'Position', [20, 50, 180, 180], ...
        'FontSize', 14, 'FontWeight', 'bold');
    
    % Texto grande para el valor
    lblValor = uilabel(pnlAna, 'Text', '0', ...
        'Position', [10, 80, 160, 40], ...
        'FontSize', 30, ...
        'HorizontalAlignment', 'center', ...
        'FontColor', [0.85 0.33 0.1]);
    
    uilabel(pnlAna, 'Text', 'Valor ADC (Bits)', ...
        'Position', [10, 50, 160, 20], ...
        'HorizontalAlignment', 'center');

    % Botón de Inicio
    btnAccion = uibutton(pnlAna, 'Text', 'INICIAR', ...
        'Position', [40, 10, 100, 30], ...
        'BackgroundColor', [0.47 0.67 0.19], ...
        'FontWeight', 'bold', ...
        'ButtonPushedFcn', @(btn,event) buclePrincipal(btn));

    % --- 4. GRÁFICA EN TIEMPO REAL ---
    ax = uiaxes(fig, 'Position', [220, 50, 450, 340]);
    title(ax, 'Señal Analógica en Tiempo Real');
    xlabel(ax, 'Tiempo (muestras)');
    ylabel(ax, 'Amplitud');
    grid(ax, 'on');
    ylim(ax, [0 4200]); 
    
    lineaAnimada = animatedline(ax, 'Color', '#0072BD', 'LineWidth', 2);
    
    % --- LÓGICA INTERNA ---
    
    function buclePrincipal(btn)
        % Evitar doble clic
        if strcmp(btn.Text, 'DETENER')
            setappdata(fig, 'corriendo', false);
            return;
        end
        
        btn.Text = 'DETENER';
        btn.BackgroundColor = [0.85, 0.33, 0.1]; % Naranja
        setappdata(fig, 'corriendo', true);
        
        s = [];
        try
            if ~modo_simulacion
                s = serialport(puertoCOM, baudRate);
                configureTerminator(s, "CR/LF");
                flush(s);
            end
            
            contador = 0;
            
            % --- BUCLE INFINITO (Hasta detener) ---
            while getappdata(fig, 'corriendo') && isvalid(fig)
                
                datosRaw = "";
                
                if modo_simulacion
                    % Simulación: Analógico es un Seno, Digital cambia cada 20 ciclos
                    valAna = 2048 + 1000*sin(contador/10);
                    valDig = double(mod(contador, 40) > 20); % 0 o 1
                    pause(0.05);
                else
                    % Lectura REAL del ESP32
                    if s.NumBytesAvailable > 0
                        datosRaw = readline(s);
                        % Formato esperado: "2048,1"
                    end
                end
                
                % Procesamiento de datos (Solo si hay datos o es simulación)
                if modo_simulacion || strlength(datosRaw) > 0
                    
                    if ~modo_simulacion
                        % 1. Separar por coma
                        partes = strsplit(datosRaw, ',');
                        if length(partes) == 2
                            valAna = str2double(partes{1});
                            valDig = str2double(partes{2});
                        else
                            valAna = NaN; valDig = NaN;
                        end
                    end
                    
                    if ~isnan(valAna) && ~isnan(valDig)
                        contador = contador + 1;
                        
                        % A) ACTUALIZAR GRÁFICA (Analógico)
                        addpoints(lineaAnimada, contador, valAna);
                        xlim(ax, [contador-100, contador+20]); % Efecto desplazamiento
                        lblValor.Text = string(valAna);
                        
                        % B) ACTUALIZAR LÁMPARA (Digital)
                        if valDig == 1
                            lampDigital.Color = [0 1 0]; % Verde
                            lblLamp.Text = 'ESTADO: ON';
                            lblLamp.FontColor = [0 0.5 0];
                        else
                            lampDigital.Color = [0.8 0.8 0.8]; % Gris
                            lblLamp.Text = 'ESTADO: OFF';
                            lblLamp.FontColor = [0.3 0.3 0.3];
                        end
                        
                        drawnow limitrate;
                    end
                end
            end
            
            % Limpieza al salir
            if ~isempty(s), delete(s); end
            btn.Text = 'INICIAR';
            btn.BackgroundColor = [0.47 0.67 0.19];
            
        catch ME
            uialert(fig, ME.message, 'Error de Puerto');
            if exist('s', 'var'), delete(s); end
            btn.Text = 'INICIAR';
            btn.BackgroundColor = [0.47 0.67 0.19];
        end
    end

    function cerrarApp(fig)
        setappdata(fig, 'corriendo', false);
        delete(fig);
    end
end