clear; clc; close all;

%% 1. CONFIGURACIÓN
serialPort = 'COM3'; % <--- ¡REVISA TU PUERTO!
baudRate = 115200;

if ~isempty(instrfind)
    fclose(instrfind); delete(instrfind);
end

s = serialport(serialPort, baudRate);
configureTerminator(s, "LF");
flush(s);

%% 2. GRÁFICAS
figure('Name', 'Monitor EMG - Zoom', 'Color', 'white');

% Subplot 1: Señales EMG (CON ZOOM 0-100)
subplot(2,1,1);
% Nota: Si tu señal cruda es muy alta (ej. 2000), no se verá en este gráfico.
% Solo veremos la procesada (RMS) que empieza desde 0.
hProc = animatedline('Color', '#D95319', 'LineWidth', 2);    
title('Señal EMG Procesada (Zoom)');
legend('RMS Filtrada');
grid on; 
ylim([0 100]); % <--- AQUÍ ESTÁ EL CAMBIO QUE PEDISTE

% Subplot 2: Servo
subplot(2,1,2);
hServo = animatedline('Color', '#77AC30', 'LineWidth', 2);   
yline(0, '--r'); yline(180, '--r');
title('Posición del Servo (ESP32)');
ylabel('Grados');
grid on; 
ylim([-10 190]);

%% 3. BUCLE DE LECTURA
disp('Monitoreando con Zoom... Presiona Ctrl+C para salir.');

while true
    try
        % Leer línea: "cruda,procesada,angulo"
        linea = readline(s);
        datos = str2double(split(linea, ',')); 
        
        if length(datos) == 3 && ~any(isnan(datos))
            % Procesamiento de datos recibidos
            val_proc = datos(2) - 1000; % Quitamos el offset que envía el ESP32
            val_angulo = datos(3) / 10; % Recuperamos el ángulo real
            
            % Graficar
            addpoints(hProc, now, val_proc); 
            addpoints(hServo, now, val_angulo);
            
            drawnow limitrate;
        end
    catch
        disp('Error de lectura o desconexión.');
        break;
    end
end
clear s;