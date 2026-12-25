%% 1. Configuración Inicial
clc; clear; close all;

% Intervalo de tiempo (Ciclo de caminata aprox 3 segundos)
t_inicio = 0.5;  
t_fin = 3.5;    

%% 2. Importación de Archivos (Función Corregida)
% Llamamos a la función robusta (definida al final del script)
[data_kin, head_kin] = leer_opensim_seguro('hemiparasis_kinematics.mot');
[data_dyn, head_dyn] = leer_opensim_seguro('hemiparasis_dynamics.sto');

%% 3. Filtrado de Datos
time_col = 1; % La primera columna es siempre tiempo
indices = find(data_kin(:,time_col) >= t_inicio & data_kin(:,time_col) <= t_fin);

% Recortar vector de tiempo
tiempo = data_kin(indices, time_col);

% --- SELECCION DE COLUMNAS (Ángulos) ---
% Buscamos la columna exacta que contenga el nombre
col_knee_r = encontrar_columna(head_kin, 'knee_angle_r');
col_knee_l = encontrar_columna(head_kin, 'knee_angle_l');

% Extraer datos de angulos
angle_knee_r = data_kin(indices, col_knee_r);
angle_knee_l = data_kin(indices, col_knee_l);

% --- SELECCION DE COLUMNAS (Torques) ---
% Nota: En archivos .sto a veces los nombres varían ligeramente (ej. _moment)
col_torq_knee_r = encontrar_columna(head_dyn, 'knee_angle_r');
col_torq_knee_l = encontrar_columna(head_dyn, 'knee_angle_l');

% Extraer datos de torques
torque_knee_r = data_dyn(indices, col_torq_knee_r);
torque_knee_l = data_dyn(indices, col_torq_knee_l);

%% 4. Generación de Gráficas

% Gráfica 1: Ángulos (Cinemática)
figure('Name', 'Analisis Cinematico - Rodilla', 'Color', 'w');
plot(tiempo, angle_knee_r, 'r', 'LineWidth', 2); hold on;
plot(tiempo, angle_knee_l, 'b--', 'LineWidth', 2);
title('Cinemática: Ángulo de Rodilla');
xlabel('Tiempo (s)'); ylabel('Ángulo (grados)');
legend('Lado Derecho (Afectado)', 'Lado Izquierdo (Sano)'); % Ajusta la leyenda según veas
grid on; axis tight;

% Gráfica 2: Torques (Dinámica)
figure('Name', 'Analisis Dinamico - Rodilla', 'Color', 'w');
plot(tiempo, torque_knee_r, 'r', 'LineWidth', 2); hold on;
plot(tiempo, torque_knee_l, 'b--', 'LineWidth', 2);
title('Dinámica: Torque de Rodilla');
xlabel('Tiempo (s)'); ylabel('Torque (N.m)');
legend('Lado Derecho', 'Lado Izquierdo');
grid on; axis tight;

%% --- FUNCIONES AUXILIARES (Copia esto al final de tu script) ---

function [data, headers] = leer_opensim_seguro(filename)
    % Abre el archivo para leer texto
    fid = fopen(filename, 'r');
    if fid == -1, error(['No se encuentra el archivo: ' filename]); end
    
    headerLines = 0;
    % Buscar donde termina el encabezado
    while true
        line = fgetl(fid);
        headerLines = headerLines + 1;
        if contains(line, 'endheader')
            break;
        end
    end
    
    % La SIGUIENTE línea contiene los nombres de las columnas
    linea_titulos = fgetl(fid);
    headerLines = headerLines + 1;
    
    % Separar los nombres de las columnas (por tabulaciones o espacios)
    headers = strsplit(strtrim(linea_titulos));
    
    fclose(fid);
    
    % Ahora leemos SOLO los números usando dlmread que es más estable
    % 'headerLines' es cuantas lineas saltar
    try
        data = dlmread(filename, '\t', headerLines, 0);
    catch
        % Si falla por el delimitador, intentamos importdata simple
        raw = importdata(filename, ' ', headerLines);
        if isstruct(raw)
            data = raw.data;
        else
            data = raw;
        end
    end
end

function idx = encontrar_columna(headers, keyword)
    % Busca la columna que contenga la palabra clave (ej. 'knee_angle_r')
    % Prioriza coincidencia exacta, si no, busca parcial
    idx = find(strcmp(headers, keyword));
    if isempty(idx)
        % Intenta buscar parcial (útil si el nombre es 'knee_angle_r_moment')
        idx = find(contains(headers, keyword));
    end
    
    if isempty(idx)
        error(['No se encontró la columna: ' keyword '. Revisa los nombres en el archivo.']);
    else
        idx = idx(1); % Si encuentra varios, toma el primero
    end
end