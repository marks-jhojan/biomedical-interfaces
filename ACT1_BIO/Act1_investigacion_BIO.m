classdef Act1_investigacion_BIO < matlab.apps.AppBase

    % Propiedades (Componentes de la Interfaz y Variables)
    properties (Access = public)
        UIFigure      matlab.ui.Figure
        GridLayout    matlab.ui.container.GridLayout
        RightPanel    matlab.ui.container.Panel
        SliderLabel   matlab.ui.control.Label
        CargaSlider   matlab.ui.control.Slider
        ResultadosPanel matlab.ui.container.Panel
        LblTorque     matlab.ui.control.Label
        LblFuerza     matlab.ui.control.Label
        UIAxes        matlab.ui.control.UIAxes
        
        % Marcador gráfico (el punto rojo que se mueve)
        PuntoOperacion 
    end

    % Constantes Biomecánicas (Datos del paciente)
    properties (Access = private)
        g = 9.81;           % Gravedad
        m_antebrazo = 1.6;  % kg
        m_guante = 0.85;    % kg
        d_m = 0.04;         % Distancia músculo (m)
        d_g = 0.15;         % Distancia CG antebrazo (m)
        d_p = 0.32;         % Distancia peso/mano (m)
    end

    methods (Access = private)

        % --- Función de cálculo principal ---
        function [Fm, Torque] = calcular_fisica(app, m_carga)
            % 1. Peso de los componentes
            W_brazo = app.m_antebrazo * app.g;
            W_guante = app.m_guante * app.g;
            W_carga = m_carga * app.g;
            
            % 2. Torque Resistente Total (Nm)
            Torque = (W_brazo * app.d_g) + (W_guante * app.d_p) + (W_carga * app.d_p);
            
            % 3. Fuerza Muscular Necesaria (N)
            Fm = Torque / app.d_m;
        end

        % --- Callback: Se ejecuta al mover el Slider ---
        function CargaSliderValueChanged(app, event)
            value = app.CargaSlider.Value;
            
            % Recalcular física con el nuevo peso
            [Fm_actual, T_actual] = app.calcular_fisica(value);
            
            % Actualizar Etiquetas de Texto
            app.SliderLabel.Text = sprintf('Carga sostenida: %.1f kg', value);
            app.LblTorque.Text = sprintf('Torque en Codo: %.2f Nm', T_actual);
            app.LblFuerza.Text = sprintf('Fuerza Bíceps: %.2f N', Fm_actual);
            
            % Actualizar posición del punto rojo en la gráfica
            app.PuntoOperacion.XData = value;
            app.PuntoOperacion.YData = Fm_actual;
        end
    end

    % --- Creación de la Interfaz (No tocar esta parte) ---
    methods (Access = public)

        function createComponents(app)
            % Crear UIFigure y ocultar hasta terminar
            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.Position = [100 100 640 480];
            app.UIFigure.Name = 'Simulador Biomecatrónico - UCACUE';

            % Grid Layout principal
            app.GridLayout = uigridlayout(app.UIFigure);
            app.GridLayout.ColumnWidth = {'1x', '1x'};
            app.GridLayout.RowHeight = {'1x', 150};

            % --- Ejes (Gráfica) ---
            app.UIAxes = uiaxes(app.GridLayout);
            title(app.UIAxes, 'Curva de Esfuerzo Muscular')
            xlabel(app.UIAxes, 'Carga Sostenida (kg)')
            ylabel(app.UIAxes, 'Fuerza Requerida Bíceps (N)')
            grid(app.UIAxes, 'on');
            app.UIAxes.Layout.Row = 1;
            app.UIAxes.Layout.Column = [1 2];

            % Generar curva estática de fondo (0 a 15kg)
            x_range = 0:0.1:15;
            y_range = zeros(size(x_range));
            for i=1:length(x_range)
                [y_range(i), ~] = app.calcular_fisica(x_range(i));
            end
            plot(app.UIAxes, x_range, y_range, 'LineWidth', 2, 'Color', [0 0.4470 0.7410]);
            hold(app.UIAxes, 'on');
            
            % Inicializar el punto rojo
            app.PuntoOperacion = plot(app.UIAxes, 0, 0, 'ro', 'MarkerSize', 10, 'MarkerFaceColor', 'r');

            % --- Panel de Control (Abajo) ---
            app.RightPanel = uipanel(app.GridLayout);
            app.RightPanel.Layout.Row = 2;
            app.RightPanel.Layout.Column = 2;
            app.RightPanel.Title = 'Control de Carga';

            % Slider
            app.CargaSlider = uislider(app.RightPanel);
            app.CargaSlider.Limits = [0 15];
            app.CargaSlider.ValueChangedFcn = createCallbackFcn(app, @CargaSliderValueChanged, true);
            app.CargaSlider.Position = [20 50 250 3];

            % Label del Slider
            app.SliderLabel = uilabel(app.RightPanel);
            app.SliderLabel.Position = [20 80 200 22];
            app.SliderLabel.Text = 'Carga sostenida: 0 kg';

            % --- Panel de Resultados (Abajo Izquierda) ---
            app.ResultadosPanel = uipanel(app.GridLayout);
            app.ResultadosPanel.Layout.Row = 2;
            app.ResultadosPanel.Layout.Column = 1;
            app.ResultadosPanel.Title = 'Resultados en Tiempo Real';
            
            app.LblTorque = uilabel(app.ResultadosPanel);
            app.LblTorque.Position = [10 60 280 22];
            app.LblTorque.Text = 'Torque en Codo: -- Nm';
            app.LblTorque.FontWeight = 'bold';
            
            app.LblFuerza = uilabel(app.ResultadosPanel);
            app.LblFuerza.Position = [10 30 280 22];
            app.LblFuerza.Text = 'Fuerza Bíceps: -- N';
            app.LblFuerza.FontWeight = 'bold';
            app.LblFuerza.FontColor = [1 0 0]; % Rojo

            % Mostrar ventana
            app.UIFigure.Visible = 'on';
            
            % Ejecutar una vez para inicializar valores en 0
            app.CargaSliderValueChanged();
        end
    end

    methods (Access = public)
        % Constructor
        function app = Act1_investigacion_BIO
            createComponents(app)
            registerApp(app, app.UIFigure)
        end

        % Destructor
        function delete(app)
            delete(app.UIFigure)
        end
    end
end