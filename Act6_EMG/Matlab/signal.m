%% CÓDIGO DE ADQUISICIÓN EMG (Con amplitud ajustable)
clear; clc; close all;

% --- 1. PARÁMETROS DE CONFIGURACIÓN ---
config.Puerto = 'COM3';       % Puerto Serial
config.Baudios = 115200;      % Velocidad de transmisión
config.WindowWidth = 5000;    % Ancho de ventana de visualización (Eje X)

% --- CONFIGURACIÓN DE AMPLITUD (EJE Y) ---
config.YMin = 500;             
config.YMax = 1500; 

% --- 2. INICIALIZACIÓN DE COMUNICACIÓN SERIAL ---
if ~isempty(instrfind), fclose(instrfind); delete(instrfind); end

try
    s = serialport(config.Puerto, config.Baudios);
    configureTerminator(s, "CR/LF");
    flush(s);
    fprintf('Conexión serial establecida en %s.\n', config.Puerto);
catch
    errordlg('Error de conexión serial. Verifique el puerto COM.', 'Error de Hardware');
    return;
end

% --- 3. INTERFAZ GRÁFICA DE USUARIO (GUI) ---
f = figure('Name', 'Interfaz de Adquisición EMG', 'Color', 'w', ...
    'Position', [100 100 1000 600], 'MenuBar', 'none', ...
    'CloseRequestFcn', @cerrar_app);

% Configuración de los ejes (Osciloscopio)
ax = axes('Parent', f, 'Position', [0.1 0.3 0.85 0.65]);
hLine = animatedline('Parent', ax, 'Color', [0 0.45 0.74], 'LineWidth', 1);
title('Monitor de Señal en Tiempo Real', 'FontSize', 12);
ylabel('Amplitud (ADC)', 'FontSize', 10);
xlabel('Muestras', 'FontSize', 10);
grid on; 

% --- AQUI SE APLICA TU CONFIGURACIÓN DE AMPLITUD ---
ylim([config.YMin config.YMax]); 
% ---------------------------------------------------

% --- VARIABLES DE ESTADO (APPLICATION DATA) ---
setappdata(f, 'estado_grabacion', 0);   % 0=Monitoreo, 1=Adquisición Activa
setappdata(f, 'flag_guardar', 0);       % Bandera de solicitud de guardado
setappdata(f, 'flag_cancelar', 0);      % Bandera de cancelación

% --- CONTROLES DE LA INTERFAZ ---
% Botón: Iniciar Grabación
btnGrabar = uicontrol('Parent', f, 'Style', 'pushbutton', 'String', 'INICIAR CAPTURA', ...
    'Units', 'normalized', 'Position', [0.1 0.05 0.25 0.15], ...
    'BackgroundColor', [0.8 0.9 0.8], 'FontSize', 11, 'FontWeight', 'bold', ...
    'Callback', @(src,ev) setappdata(f, 'estado_grabacion', 1));

% Botón: Finalizar y Guardar
btnGuardar = uicontrol('Parent', f, 'Style', 'pushbutton', 'String', 'GUARDAR DATOS', ...
    'Units', 'normalized', 'Position', [0.37 0.05 0.25 0.15], ...
    'BackgroundColor', [0.8 0.8 0.9], 'FontSize', 11, 'FontWeight', 'bold', ...
    'Enable', 'off', ...
    'Callback', @(src,ev) setappdata(f, 'flag_guardar', 1));

% Botón: Cancelar
btnCancelar = uicontrol('Parent', f, 'Style', 'pushbutton', 'String', 'CANCELAR', ...
    'Units', 'normalized', 'Position', [0.65 0.05 0.25 0.15], ...
    'BackgroundColor', [0.9 0.8 0.8], 'FontSize', 11, 'FontWeight', 'bold', ...
    'Enable', 'off', ...
    'Callback', @(src,ev) setappdata(f, 'flag_cancelar', 1));

% --- 4. BUCLE PRINCIPAL DE ADQUISICIÓN ---
contador_muestras = 0;
buffer_datos = []; 

while isvalid(f)
    % A. Lectura y Visualización
    if s.NumBytesAvailable > 0
        raw_str = readline(s);
        val = str2double(raw_str);
        
        if ~isnan(val)
            contador_muestras = contador_muestras + 1;
            
            % Actualización de gráfica
            addpoints(hLine, contador_muestras, val);
            ax.XLim = [contador_muestras - config.WindowWidth, contador_muestras];
            
            % Almacenamiento en buffer si la grabación está activa
            if getappdata(f, 'estado_grabacion') == 1
                buffer_datos = [buffer_datos; val];
                
                % Actualización de estado visual (solo al inicio del evento)
                if length(buffer_datos) == 1
                     title(ax, 'ADQUISICIÓN ACTIVA - GRABANDO...', 'Color', 'r');
                     set(btnGrabar, 'Enable', 'off');
                     set(btnGuardar, 'Enable', 'on');
                     set(btnCancelar, 'Enable', 'on');
                end
            end
            
            % Refresco de pantalla optimizado
            if mod(contador_muestras, 50) == 0, drawnow limitrate; end
        end
    else
        pause(0.001); % Evitar saturación de CPU
    end
    
    % B. Rutina de Guardado
    if getappdata(f, 'flag_guardar') == 1
        nombre_archivo = 'Datos_EMG_Raw.mat';
        
        % Exportación de variable al entorno
        save(nombre_archivo, 'buffer_datos');
        
        fprintf('Datos almacenados: %d muestras en %s\n', length(buffer_datos), nombre_archivo);
        msgbox('Archivo .mat generado exitosamente.', 'Exportación Completa');
        
        % Reinicio de variables de estado
        buffer_datos = [];
        setappdata(f, 'estado_grabacion', 0);
        setappdata(f, 'flag_guardar', 0);
        
        % Restablecimiento de controles
        title(ax, 'Monitor de Señal en Tiempo Real', 'Color', 'k');
        set(btnGrabar, 'Enable', 'on');
        set(btnGuardar, 'Enable', 'off');
        set(btnCancelar, 'Enable', 'off');
    end
    
    % C. Rutina de Cancelación
    if getappdata(f, 'flag_cancelar') == 1
        buffer_datos = [];
        setappdata(f, 'estado_grabacion', 0);
        setappdata(f, 'flag_cancelar', 0);
        
        title(ax, 'Monitor de Señal en Tiempo Real (Captura Cancelada)', 'Color', 'k');
        set(btnGrabar, 'Enable', 'on');
        set(btnGuardar, 'Enable', 'off');
        set(btnCancelar, 'Enable', 'off');
    end
end

% --- 5. FUNCIÓN DE CIERRE DE RECURSOS ---
function cerrar_app(src, ~)
    % Liberación segura del puerto serial y cierre de la figura
    try 
        s_obj = evalin('base', 's'); 
        delete(s_obj); 
    catch
    end 
    
    if ~isempty(instrfind), delete(instrfind); end
    delete(src);
end