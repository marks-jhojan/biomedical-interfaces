%% ANÁLISIS BIOMECÁNICO: PROCESAMIENTO DE SEÑALES Y CINEMÁTICA
% V2.0: Incluye Normalización (0-1) y Corrección de carga de archivos

clear; clc; close all;

% =========================================================================
% 1. IMPORTACIÓN Y PROCESAMIENTO DE SEÑALES BIOELÉCTRICAS (EMG)
% =========================================================================

% Carga del archivo de datos crudos
archivo_emg = 'Datos_EMG_Raw.mat';
if isfile(archivo_emg)
    load(archivo_emg);
    
    % --- BLOQUE ROBUSTO DE CARGA DE VARIABLES ---
    if exist('datos_sesion', 'var')
        emg_raw = datos_sesion; 
    elseif exist('datos_emg', 'var')
        emg_raw = datos_emg;
    elseif exist('buffer_datos', 'var') % <--- Tu variable real
        emg_raw = buffer_datos;
    else
        vars = who;
        error(['No se encontró la variable EMG. Variables disponibles: ' strjoin(vars', ', ')]); 
    end
else
    error('Error: Archivo "Datos_EMG_Raw.mat" no encontrado.');
end

% Parámetros de muestreo
Fs = 1000;                      % Frecuencia de muestreo (Hz)
t_emg = (0:length(emg_raw)-1) / Fs; % Vector de tiempo

% A. Eliminación de Componente Continua (Offset DC)
emg_sin_dc = emg_raw - mean(emg_raw);

% B. Filtrado Digital (Pasa-Banda Butterworth 4to Orden, 20-450 Hz)
fc = [20 450];                  
[b, a] = butter(4, fc/(Fs/2), 'bandpass');
emg_filt = filtfilt(b, a, emg_sin_dc);

% C. Envolvente Lineal (Rectificación + Suavizado)
window_width = 250;             
emg_env_raw = movmean(abs(emg_filt), window_width); 

% --- D. NORMALIZACIÓN (¡LO QUE PIDIÓ EL INGENIERO!) ---
% Convertimos la señal a una escala de 0 a 1 (donde 1 es tu máximo esfuerzo)
max_val = max(emg_env_raw);
emg_env = emg_env_raw / max_val; % Ahora el pico máximo valdrá exactamente 1

% =========================================================================
% 2. IMPORTACIÓN Y CÁLCULO CINEMÁTICO (KINOVEA)
% =========================================================================

archivo_kino = 'kinovea.xlsx'; 
try
    kino_data = readmatrix(archivo_kino);
    t_kino = kino_data(:,1);
    
    % Asignación de columnas (Kinovea export: Time, O, A, B)
    Knee_Coord  = [kino_data(:,2), kino_data(:,3)]; 
    Hip_Coord   = [kino_data(:,4), kino_data(:,5)]; 
    Ankle_Coord = [kino_data(:,6), kino_data(:,7)]; 
    
    % Vectores
    V_Femur = Hip_Coord - Knee_Coord;   
    V_Tibia = Ankle_Coord - Knee_Coord; 
    
    % Cálculo de Ángulo
    dot_prod = dot(V_Femur, V_Tibia, 2);
    magnitudes = vecnorm(V_Femur, 2, 2) .* vecnorm(V_Tibia, 2, 2);
    theta_rad = acos(dot_prod ./ magnitudes);
    angulo_calc = rad2deg(theta_rad);
    
catch
    error('Error leyendo el Excel "kinovea.xlsx". Revisa que exista y no tenga texto en la fila 1.');
end

% =========================================================================
% 3. GENERACIÓN DE GRÁFICAS ACTUALIZADAS (ESCALA 0-1)
% =========================================================================

% --- FIGURA 1: ETAPAS DE PROCESAMIENTO ---
f1 = figure('Name', 'Figura 1: Procesamiento EMG', 'Color', 'w', 'Position', [50 50 800 800]);

subplot(3,1,1);
plot(t_emg, emg_sin_dc, 'Color', [0.6 0.6 0.6], 'LineWidth', 0.5);
title('A. Señal EMG Cruda (ADC)', 'FontWeight', 'bold');
ylabel('Amplitud'); grid on; xlim([0 max(t_emg)]);

subplot(3,1,2);
plot(t_emg, emg_filt, 'Color', [0 0.45 0.74], 'LineWidth', 0.5);
title('B. Señal Filtrada (20-450 Hz)', 'FontWeight', 'bold');
ylabel('mV est.'); grid on; xlim([0 max(t_emg)]);

subplot(3,1,3);
% Gráfica NORMALIZADA
area(t_emg, emg_env, 'FaceColor', [0.85 0.33 0.1], 'FaceAlpha', 0.6, 'EdgeColor', 'none');
hold on; plot(t_emg, emg_env, 'Color', [0.85 0.33 0.1], 'LineWidth', 1.5);
title('C. Envolvente Normalizada (0 a 1)', 'FontWeight', 'bold');
ylabel('Activación (% MVC)'); xlabel('Tiempo (s)'); 
ylim([0 1.1]); % Dejamos un margen arriba del 1
grid on; xlim([0 max(t_emg)]);

saveas(f1, 'Fig1_Etapas_Procesamiento_EMG.png');


% --- FIGURA 2: CINEMÁTICA (Igual que antes) ---
f2 = figure('Name', 'Figura 2: Cinemática', 'Color', 'w', 'Position', [100 100 800 400]);
plot(t_kino, angulo_calc, 'b-', 'LineWidth', 2);
title('Goniometría Virtual: Ángulo de Rodilla', 'FontSize', 12, 'FontWeight', 'bold');
ylabel('Ángulo articular (°)', 'FontSize', 11);
xlabel('Tiempo (s)', 'FontSize', 11);
grid on; xlim([0 max(t_emg)]); ylim([min(angulo_calc)-5, 185]); 
saveas(f2, 'Fig2_Cinematica_Rodilla.png');


% --- FIGURA 3: CORRELACIÓN (AHORA CON EMG 0-1) ---
f3 = figure('Name', 'Figura 3: Correlación', 'Color', 'w', 'Position', [150 150 900 500]);

% Eje Izquierdo: EMG NORMALIZADO
yyaxis left
area(t_emg, emg_env, 'FaceColor', [0.85 0.33 0.1], 'FaceAlpha', 0.4, 'EdgeColor', 'none');
hold on; 
plot(t_emg, emg_env, 'Color', [0.85 0.33 0.1], 'LineWidth', 2);
ylabel('Activación Normalizada (0 - 1)', 'FontSize', 12, 'FontWeight', 'bold');
set(gca, 'YColor', [0.85 0.33 0.1]); 
ylim([0 1.2]); % Escala optimizada para ver el 1 claro

% Eje Derecho: Cinemática
yyaxis right
plot(t_kino, angulo_calc, 'b-', 'LineWidth', 2.5);
ylabel('Ángulo de Rodilla (°)', 'FontSize', 12, 'FontWeight', 'bold');
set(gca, 'YColor', 'b'); 
ylim([min(angulo_calc)-10, 190]); 

% Marcador de Pico (Siempre será 1.0)
[~, idx_pico] = max(emg_env);
t_pico = t_emg(idx_pico);
xline(t_pico, '--k', 'Máx Esfuerzo (1.0)', 'LineWidth', 1.5, 'LabelVerticalAlignment', 'bottom');

title('Análisis Electromecánico: Relación Normalizada', 'FontSize', 14);
xlabel('Tiempo (s)', 'FontSize', 12);
grid on; xlim([0 max(t_emg)]);
legend({'Envolvente (Norm)', 'EMG (Norm)', 'Cinemática'}, 'Location', 'northwest');

saveas(f3, 'Fig3_Correlacion_Electromecanica.png');

fprintf('¡Listo! Gráficas normalizadas de 0 a 1 generadas.\n');