classdef Assignment < matlab.apps.AppBase

    % Properties that correspond to app components
    properties (Access = public)
        UIFigure                       matlab.ui.Figure
        OpenLoadSimulationButton       matlab.ui.control.Button
        SaveSimulationButton           matlab.ui.control.Button
        Image3_3                       matlab.ui.control.Image
        Image5                         matlab.ui.control.Image
        StressAnalysisLabel_2          matlab.ui.control.Label
        StressAnalysisLabel            matlab.ui.control.Label
        ComponentStressPanel           matlab.ui.container.Panel
        StressStatusTextArea           matlab.ui.control.TextArea
        StressStatusTextAreaLabel      matlab.ui.control.Label
        ResistorLamp                   matlab.ui.control.Lamp
        ResistorLampLabel              matlab.ui.control.Label
        CapacitorLamp                  matlab.ui.control.Lamp
        CapacitorLampLabel             matlab.ui.control.Label
        DiodeLamp                      matlab.ui.control.Lamp
        DiodeLampLabel                 matlab.ui.control.Label
        SmoothingCapacitorSwitch       matlab.ui.control.Switch
        SmoothingCapacitorSwitchLabel  matlab.ui.control.Label
        UpdatePlot                     matlab.ui.control.StateButton
        Image3_2                       matlab.ui.control.Image
        StageTextArea                  matlab.ui.control.TextArea
        StageTextAreaLabel             matlab.ui.control.Label
        CircuitParametersLabel_2       matlab.ui.control.Label
        CircuitParametersLabel         matlab.ui.control.Label
        Image2                         matlab.ui.control.Image
        Image                          matlab.ui.control.Image
        CapacitanceEditField           matlab.ui.control.NumericEditField
        CapacitanceFEditFieldLabel     matlab.ui.control.Label
        VoltageWeaverLabel_2           matlab.ui.control.Label
        LoadResistanceEditField        matlab.ui.control.NumericEditField
        LoadResistanceEditFieldLabel   matlab.ui.control.Label
        RippleVoltageVppTextArea       matlab.ui.control.TextArea
        RippleVoltageVppTextAreaLabel  matlab.ui.control.Label
        VoltageWeaverLabel             matlab.ui.control.Label
        FrequencyHzEditField           matlab.ui.control.NumericEditField
        FrequencyHzEditFieldLabel      matlab.ui.control.Label
        VoltageVEditField              matlab.ui.control.NumericEditField
        VoltageVEditFieldLabel         matlab.ui.control.Label
        CircuitTypeDropDown            matlab.ui.control.DropDown
        CircuitTypeDropDownLabel       matlab.ui.control.Label
        Image3                         matlab.ui.control.Image
        Image4                         matlab.ui.control.Image
        UIAxes                         matlab.ui.control.UIAxes
    end

    
    properties (Access = private)
        outputVoltage = [];
        inputVoltage = [];
        timeVector = [];
        
        % Component ratings for stress analysis
        diodeMaxVoltage = 50;        % Volts
        diodeMaxCurrent = 1;         % Amps  
        capacitorMaxVoltage = 25;    % Volts
        resistorMaxPower = 0.25;     % Watts (1/4W)

        simulationData = struct();
    end
methods (Access = private)
    
        function isValid = validateInputs(app)
            isValid = true;
            if app.VoltageVEditField.Value <= 0
                uialert(app.UIFigure, 'Please enter a positive voltage value.', 'Invalid Voltage');
                isValid = false;
                return;
            end
            if app.FrequencyHzEditField.Value <= 0
                uialert(app.UIFigure, 'Please enter a positive frequency value.', 'Invalid Frequency');
                isValid = false;
                return;
            end
            if app.LoadResistanceEditField.Value <= 0
                uialert(app.UIFigure, 'Please enter a positive load resistance value.', 'Invalid Resistance');
                isValid = false;
                return;
            end
            if app.SmoothingCapacitorSwitch.Value
                if app.CapacitanceEditField.Value <= 0
                    uialert(app.UIFigure, 'Please enter a positive capacitance value when capacitor is enabled.', 'Invalid Capacitance');
                    isValid = false;
                    return;
                end
                if app.CapacitanceEditField.Value > 1
                    uialert(app.UIFigure, 'Capacitance value seems too large. Typical values are in microfarads (e.g., 100e-6).', 'Large Capacitance');
                end
            end
            app.StageTextArea.Value = 'Stage 3: Inputs validated successfully';
                end
        
        function [t, V_out, V_ripple_pp] = simulateCircuit(app, circuitType, Vmax, freq, Rl, capEnabled)
            t = linspace(0, 3/freq, 3000); 
            V_ac = Vmax * sin(2 * pi * freq * t);
            
            % Store the input voltage for plotting
            app.inputVoltage = V_ac;
            app.timeVector = t;
            
            if strcmp(circuitType, 'Half Wave Rectifier')
                V_rectified = app.halfWaveRectify(V_ac);
            else 
                V_rectified = app.fullWaveRectify(V_ac);
            end
            
            if strcmp(capEnabled, 'On')
                C = app.CapacitanceEditField.Value; 
                V_out = app.simulateCapacitor(V_rectified, t, Rl, C);
                V_ripple_pp = app.calculateRippleVoltage(Vmax, freq, Rl, C, circuitType);
            else
                V_out = V_rectified;
                V_ripple_pp = NaN;
            end
            
            % STORE THE OUTPUT VOLTAGE for stress analysis
            app.outputVoltage = V_out;
        end
        
        function V_smoothed = simulateCapacitor(app, V_rectified, t, Rl, C)
            V_smoothed = zeros(size(V_rectified));
            V_smoothed(1) = V_rectified(1);
            dt = t(2) - t(1); 
            for i = 2:length(t)
                if V_rectified(i) > V_smoothed(i-1)
                    V_smoothed(i) = V_rectified(i);
                else
                    V_smoothed(i) = V_smoothed(i-1) * exp(-dt / (Rl * C));
                end
            end
                    
                end
        
        function V_ripple_pp = calculateRippleVoltage(app, Vmax, f, Rl, C, circuitType)
            if strcmp(circuitType, 'Half Wave Rectifier')
                % For half-wave: V_ripple = Vmax / (f * Rl * C)
                V_ripple_pp = Vmax / (f * Rl * C);
            else
                % For full-wave: V_ripple = Vmax / (2 * f * Rl * C)
                V_ripple_pp = Vmax / (2 * f * Rl * C);
            end
        end
        
        function V_out = halfWaveRectify(app, V_in)
            V_out = max(V_in, 0);
        end
        
        function V_out = fullWaveRectify(app, V_in)
            V_out = abs(V_in);
        end
  function updateComponentStress(app)
    if isempty(app.outputVoltage)
        return;
    end
    
    % Calculate actual operating conditions
    maxOutputVoltage = max(app.outputVoltage);
    R = app.LoadResistanceEditField.Value;
    avgOutputVoltage = mean(app.outputVoltage);
    rmsCurrent = avgOutputVoltage / R;
    powerDissipation = rmsCurrent^2 * R;
    
    % Calculate stress percentages
    diodeVoltageStress = (maxOutputVoltage / app.diodeMaxVoltage) * 100;
    diodeCurrentStress = (rmsCurrent / app.diodeMaxCurrent) * 100;
    diodeStress = max(diodeVoltageStress, diodeCurrentStress);
    
    capacitorStress = (maxOutputVoltage / app.capacitorMaxVoltage) * 100;
    resistorStress = (powerDissipation / app.resistorMaxPower) * 100;
    
    % Update visual indicators
    % Diode Lamp
    if diodeStress > 80
        app.DiodeLamp.Color = [1 0 0]; % Red - danger
    elseif diodeStress > 60  
        app.DiodeLamp.Color = [1 1 0]; % Yellow - warning
    else
        app.DiodeLamp.Color = [0 1 0]; % Green - safe
    end
    
    % Capacitor Lamp
    if capacitorStress > 80
        app.CapacitorLamp.Color = [1 0 0]; % Red - danger
    elseif capacitorStress > 60  
        app.CapacitorLamp.Color = [1 1 0]; % Yellow - warning
    else
        app.CapacitorLamp.Color = [0 1 0]; % Green - safe
    end
    
    % Resistor Lamp
    if resistorStress > 80
        app.ResistorLamp.Color = [1 0 0]; % Red - danger
    elseif resistorStress > 60  
        app.ResistorLamp.Color = [1 1 0]; % Yellow - warning
    else
        app.ResistorLamp.Color = [0 1 0]; % Green - safe
    end
    
    % Update status text
    updateStressStatus(app, diodeStress, capacitorStress, resistorStress);
end
        
        % Update status messages
        function updateStressStatus(app, diodeStress, capacitorStress, resistorStress)
            warnings = {};
            
            if diodeStress > 80
                warnings{end+1} = '⚠ Diode near maximum rating!';
            elseif diodeStress > 60
                warnings{end+1} = '⚠ Diode approaching limits';
            end
            
            if capacitorStress > 80
                warnings{end+1} = '⚠ Capacitor voltage exceeded!';
            elseif capacitorStress > 60
                warnings{end+1} = '⚠ Capacitor near voltage limit';
            end
            
            if resistorStress > 80
                warnings{end+1} = '⚠ Resistor may overheat!';
            elseif resistorStress > 60
                warnings{end+1} = '⚠ Resistor power high';
            end
            
            if isempty(warnings)
                app.StressStatusTextArea.Value = '✓ All components within safe limits';
                app.StressStatusTextArea.FontColor = [0 0.5 0];
            else
                statusText = strjoin(warnings, newline);
                app.StressStatusTextArea.Value = statusText;
                app.StressStatusTextArea.FontColor = [0.8 0 0];
            end
        end

end

    % Callbacks that handle component events
    methods (Access = private)

        % Value changed function: SmoothingCapacitorSwitch
        function SmoothingCapacitorSwitchValueChanged(app, event)
            value = app.SmoothingCapacitorSwitch.Value;
            if strcmp(value, 'On')
                app.StageTextArea.Value = 'Stage 3: Capacitor Enabled';
                app.CapacitanceEditField.Enable = 'on';
                app.CapacitanceFEditFieldLabel.Enable = 'on';
                app.CapacitanceFEditFieldLabel.FontColor = [0 0 0]; % Black
            else
                app.StageTextArea.Value = 'Stage 3: Capacitor Disabled';
                app.CapacitanceEditField.Enable = 'off';
                app.CapacitanceFEditFieldLabel.Enable = 'off';
                app.CapacitanceFEditFieldLabel.FontColor = [0.5 0.5 0.5]; % Gray
                app.CapacitanceEditField.Value = 0.0001;
                app.RippleVoltageVppTextArea.Value = 'N/A';
            end
        end

        % Value changed function: UpdatePlot
        function UpdatePlotValueChanged(app, event)
            value = app.UpdatePlot.Value;
            if ~app.validateInputs()
                app.StageTextArea.Value = 'Stage 2: Error - Check Inputs';
                return;
            end
            
            app.StageTextArea.Value = 'Stage 2: Running Simulation';
            circuitType = app.CircuitTypeDropDown.Value;
            Vmax = app.VoltageVEditField.Value;
            frequency = app.FrequencyHzEditField.Value;
            resistance = app.LoadResistanceEditField.Value;
            capacitorEnabled = app.SmoothingCapacitorSwitch.Value;
            
            [t, V_out, V_ripple_pp] = app.simulateCircuit(circuitType, Vmax, frequency, resistance, capacitorEnabled);
            
            % Plot both input and output voltages
            plot(app.UIAxes, t, app.inputVoltage, 'b-', 'LineWidth', 1);
            hold(app.UIAxes, 'on');
            plot(app.UIAxes, t, V_out, 'r-', 'LineWidth', 2);
            hold(app.UIAxes, 'off');
            
            grid(app.UIAxes, 'on');
            title(app.UIAxes, [circuitType ' - Output Voltage'], 'FontSize', 12);
            xlabel(app.UIAxes, 'Time (s)');
            ylabel(app.UIAxes, 'Voltage (V)');
            legend(app.UIAxes, 'Input AC', 'Output DC', 'Location', 'best');
            
            app.StageTextArea.Value = 'Stage 4: Simulation Complete';
            
            if strcmp(capacitorEnabled, 'On')
                app.RippleVoltageVppTextArea.Value = sprintf('%.3f V', V_ripple_pp);
            end
            updateComponentStress(app);
        end

        % Button pushed function: SaveSimulationButton
        function SaveSimulationButtonPushed(app, event)
           if isempty(app.outputVoltage)
                uialert(app.UIFigure, 'No simulation data to save. Run a simulation first.', 'No Data');
                return;
            end
            
            timestamp = datestr(now, 'yyyy-mm-dd_HH-MM-SS');
            defaultName = sprintf('Simulation_%s.mat', timestamp);
            
         
            [filename, pathname] = uiputfile({'*.mat', 'MAT-files (*.mat)'}, ...
                                             'Save Simulation Data', ...
                                             defaultName);
            
            if filename == 0  
                return;
            end
            
            simulationData = struct();
            simulationData.circuitType = app.CircuitTypeDropDown.Value;
            simulationData.voltage = app.VoltageVEditField.Value;
            simulationData.frequency = app.FrequencyHzEditField.Value;
            simulationData.resistance = app.LoadResistanceEditField.Value;
            simulationData.capacitorEnabled = app.SmoothingCapacitorSwitch.Value;
            simulationData.capacitance = app.CapacitanceEditField.Value;
            simulationData.timeVector = app.timeVector;
            simulationData.inputVoltage = app.inputVoltage;
            simulationData.outputVoltage = app.outputVoltage;
            simulationData.saveTime = datetime('now');
            
            fullpath = fullfile(pathname, filename);
            save(fullpath, 'simulationData');
            
            app.StageTextArea.Value = sprintf('Simulation saved to: %s', filename);
            uialert(app.UIFigure, sprintf('Simulation saved successfully!\n%s', filename), 'Save Complete');
        end

        % Button pushed function: OpenLoadSimulationButton
        function OpenLoadSimulationButtonPushed(app, event)
           [filename, pathname] = uigetfile({'*.mat', 'MAT-files (*.mat)'}, ...
                                     'Load Simulation Data');
            if filename == 0 
                return;
            end
            
            try
                fullpath = fullfile(pathname, filename);
                loadedData = load(fullpath);
                simData = loadedData.simulationData;
                
                
                app.CircuitTypeDropDown.Value = simData.circuitType;
                app.VoltageVEditField.Value = simData.voltage;
                app.FrequencyHzEditField.Value = simData.frequency;
                app.LoadResistanceEditField.Value = simData.resistance;
                app.SmoothingCapacitorSwitch.Value = simData.capacitorEnabled;
                
                
                app.SmoothingCapacitorSwitchValueChanged(event);
                
                app.CapacitanceEditField.Value = simData.capacitance;
                
               
                app.timeVector = simData.timeVector;
                app.inputVoltage = simData.inputVoltage;
                app.outputVoltage = simData.outputVoltage;
                
                
                plot(app.UIAxes, app.timeVector, app.inputVoltage, 'b-', 'LineWidth', 1);
                hold(app.UIAxes, 'on');
                plot(app.UIAxes, app.timeVector, app.outputVoltage, 'r-', 'LineWidth', 2);
                hold(app.UIAxes, 'off');
                
                grid(app.UIAxes, 'on');
                title(app.UIAxes, [simData.circuitType ' - Loaded Simulation'], 'FontSize', 12);
                xlabel(app.UIAxes, 'Time (s)');
                ylabel(app.UIAxes, 'Voltage (V)');
                legend(app.UIAxes, 'Input AC', 'Output DC', 'Location', 'best');
                
                
                if strcmp(simData.capacitorEnabled, 'On')
                    circuitType = simData.circuitType;
                    Vmax = simData.voltage;
                    f = simData.frequency;
                    Rl = simData.resistance;
                    C = simData.capacitance;
                    
                    if strcmp(circuitType, 'Half Wave Rectifier')
                        V_ripple_pp = Vmax / (f * Rl * C);
                    else
                        V_ripple_pp = Vmax / (2 * f * Rl * C);
                    end
                    app.RippleVoltageVppTextArea.Value = sprintf('%.3f V', V_ripple_pp);
                else
                    app.RippleVoltageVppTextArea.Value = 'N/A';
                end
                
                
                updateComponentStress(app);
                
                
                saveTimeStr = datestr(simData.saveTime, 'yyyy-mm-dd HH:MM:SS');
                statusMsg = sprintf('Simulation loaded: %s\nSaved: %s', filename, saveTimeStr);
                app.StageTextArea.Value = statusMsg;
                
                uialert(app.UIFigure, 'Simulation loaded successfully!', 'Load Complete');
                
            catch ME
                uialert(app.UIFigure, 'Error loading simulation file. File may be corrupted.', 'Load Error');
                disp(ME.message);
            end
        end

        % Callback function
        function AskChatGPTButtonPushed(app, event)
            persistent chatFig chatTextArea
    
    % Check if chat window already exists
    if isempty(chatFig) || ~isvalid(chatFig)
        % Create new chat window
        chatFig = uifigure('Name', 'ChatGPT Assistant', ...
                   'Position', [100 100 600 400], ...
                   'CloseRequestFcn', @(src,event) onChatClose);
    
        initialText = 'ChatGPT Assistant - Ready!\n\nAsk questions about your circuit design, simulation results, or electronics concepts.\n';
chatTextArea.Value = ['ChatGPT Assistant - Ready!', newline, newline, ...
                      'Ask questions about your circuit design, simulation results, or electronics concepts.', ...
                      newline, newline];
        
        % Input field
        inputField = uitextarea(chatFig, ...
            'Position', [20 20 460 50], ...
            'Placeholder', 'Type your question here...');
        
        % Send button
        sendBtn = uibutton(chatFig, ...
            'Position', [490 20 90 50], ...
            'Text', 'Send', ...
            'ButtonPushedFcn', @(btn,event) sendToChatGPT(app, inputField, chatTextArea));
        
        % Settings button
        settingsBtn = uibutton(chatFig, ...
            'Position', [20 340 100 30], ...
            'Text', 'Settings', ...
            'ButtonPushedFcn', @(btn,event) openSettings(app));
    else
        % Bring existing window to front
        figure(chatFig);
    end
        end
    end

    % Component initialization
    methods (Access = private)

        % Create UIFigure and components
        function createComponents(app)

            % Get the file path for locating images
            pathToMLAPP = fileparts(mfilename('fullpath'));

            % Create UIFigure and hide until all components are created
            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.AutoResizeChildren = 'off';
            app.UIFigure.Color = [0.7098 0.8863 1];
            app.UIFigure.Position = [100 100 1401 756];
            app.UIFigure.Name = 'MATLAB App';

            % Create UIAxes
            app.UIAxes = uiaxes(app.UIFigure);
            title(app.UIAxes, 'Simulation')
            xlabel(app.UIAxes, 'X')
            ylabel(app.UIAxes, 'Y')
            zlabel(app.UIAxes, 'Z')
            app.UIAxes.FontName = 'Baskerville Old Face';
            app.UIAxes.FontWeight = 'bold';
            app.UIAxes.FontSize = 18;
            colormap(app.UIAxes, 'sky')
            app.UIAxes.Position = [18 412 609 249];

            % Create Image4
            app.Image4 = uiimage(app.UIFigure);
            app.Image4.ScaleMethod = 'none';
            app.Image4.Position = [442 144 297 231];
            app.Image4.ImageSource = fullfile(pathToMLAPP, 'maia elbanna.png');

            % Create Image3
            app.Image3 = uiimage(app.UIFigure);
            app.Image3.ScaleMethod = 'stretch';
            app.Image3.Position = [24 20 429 351];
            app.Image3.ImageSource = fullfile(pathToMLAPP, 'border.png');

            % Create CircuitTypeDropDownLabel
            app.CircuitTypeDropDownLabel = uilabel(app.UIFigure);
            app.CircuitTypeDropDownLabel.HorizontalAlignment = 'right';
            app.CircuitTypeDropDownLabel.FontName = 'Baskerville Old Face';
            app.CircuitTypeDropDownLabel.FontSize = 16;
            app.CircuitTypeDropDownLabel.FontWeight = 'bold';
            app.CircuitTypeDropDownLabel.Position = [79 253 85 22];
            app.CircuitTypeDropDownLabel.Text = 'Circuit Type';

            % Create CircuitTypeDropDown
            app.CircuitTypeDropDown = uidropdown(app.UIFigure);
            app.CircuitTypeDropDown.Items = {'Full Wave Rectifier', 'Half Wave Rectifier'};
            app.CircuitTypeDropDown.FontName = 'Baskerville Old Face';
            app.CircuitTypeDropDown.FontSize = 16;
            app.CircuitTypeDropDown.FontWeight = 'bold';
            app.CircuitTypeDropDown.Position = [179 253 184 22];
            app.CircuitTypeDropDown.Value = 'Full Wave Rectifier';

            % Create VoltageVEditFieldLabel
            app.VoltageVEditFieldLabel = uilabel(app.UIFigure);
            app.VoltageVEditFieldLabel.HorizontalAlignment = 'right';
            app.VoltageVEditFieldLabel.FontName = 'Baskerville Old Face';
            app.VoltageVEditFieldLabel.FontSize = 16;
            app.VoltageVEditFieldLabel.FontWeight = 'bold';
            app.VoltageVEditFieldLabel.Position = [79 217 81 22];
            app.VoltageVEditFieldLabel.Text = 'Voltage (V):';

            % Create VoltageVEditField
            app.VoltageVEditField = uieditfield(app.UIFigure, 'numeric');
            app.VoltageVEditField.FontName = 'Baskerville Old Face';
            app.VoltageVEditField.FontSize = 16;
            app.VoltageVEditField.FontWeight = 'bold';
            app.VoltageVEditField.Position = [175 217 100 22];

            % Create FrequencyHzEditFieldLabel
            app.FrequencyHzEditFieldLabel = uilabel(app.UIFigure);
            app.FrequencyHzEditFieldLabel.HorizontalAlignment = 'right';
            app.FrequencyHzEditFieldLabel.FontName = 'Baskerville Old Face';
            app.FrequencyHzEditFieldLabel.FontSize = 16;
            app.FrequencyHzEditFieldLabel.FontWeight = 'bold';
            app.FrequencyHzEditFieldLabel.Position = [79 185 108 22];
            app.FrequencyHzEditFieldLabel.Text = 'Frequency (Hz):';

            % Create FrequencyHzEditField
            app.FrequencyHzEditField = uieditfield(app.UIFigure, 'numeric');
            app.FrequencyHzEditField.FontName = 'Baskerville Old Face';
            app.FrequencyHzEditField.FontSize = 16;
            app.FrequencyHzEditField.FontWeight = 'bold';
            app.FrequencyHzEditField.Position = [202 185 100 22];

            % Create VoltageWeaverLabel
            app.VoltageWeaverLabel = uilabel(app.UIFigure);
            app.VoltageWeaverLabel.HorizontalAlignment = 'center';
            app.VoltageWeaverLabel.FontName = 'Baskerville Old Face';
            app.VoltageWeaverLabel.FontSize = 70;
            app.VoltageWeaverLabel.FontWeight = 'bold';
            app.VoltageWeaverLabel.FontColor = [1 1 1];
            app.VoltageWeaverLabel.Position = [451 613 459 93];
            app.VoltageWeaverLabel.Text = 'Voltage Weaver';

            % Create RippleVoltageVppTextAreaLabel
            app.RippleVoltageVppTextAreaLabel = uilabel(app.UIFigure);
            app.RippleVoltageVppTextAreaLabel.HorizontalAlignment = 'right';
            app.RippleVoltageVppTextAreaLabel.FontName = 'Baskerville Old Face';
            app.RippleVoltageVppTextAreaLabel.FontSize = 18;
            app.RippleVoltageVppTextAreaLabel.FontWeight = 'bold';
            app.RippleVoltageVppTextAreaLabel.Position = [745 568 166 24];
            app.RippleVoltageVppTextAreaLabel.Text = 'Ripple Voltage (Vpp): ';

            % Create RippleVoltageVppTextArea
            app.RippleVoltageVppTextArea = uitextarea(app.UIFigure);
            app.RippleVoltageVppTextArea.Editable = 'off';
            app.RippleVoltageVppTextArea.HorizontalAlignment = 'center';
            app.RippleVoltageVppTextArea.FontName = 'Baskerville Old Face';
            app.RippleVoltageVppTextArea.FontSize = 25;
            app.RippleVoltageVppTextArea.FontWeight = 'bold';
            app.RippleVoltageVppTextArea.BackgroundColor = [0.7098 0.8863 1];
            app.RippleVoltageVppTextArea.Position = [753 531 150 36];
            app.RippleVoltageVppTextArea.Value = {'0.00'};

            % Create LoadResistanceEditFieldLabel
            app.LoadResistanceEditFieldLabel = uilabel(app.UIFigure);
            app.LoadResistanceEditFieldLabel.HorizontalAlignment = 'right';
            app.LoadResistanceEditFieldLabel.FontName = 'Baskerville Old Face';
            app.LoadResistanceEditFieldLabel.FontSize = 16;
            app.LoadResistanceEditFieldLabel.FontWeight = 'bold';
            app.LoadResistanceEditFieldLabel.Position = [79 149 138 22];
            app.LoadResistanceEditFieldLabel.Text = 'Load Resistance (Ω):';

            % Create LoadResistanceEditField
            app.LoadResistanceEditField = uieditfield(app.UIFigure, 'numeric');
            app.LoadResistanceEditField.FontName = 'Baskerville Old Face';
            app.LoadResistanceEditField.FontSize = 16;
            app.LoadResistanceEditField.FontWeight = 'bold';
            app.LoadResistanceEditField.Position = [232 149 100 22];

            % Create VoltageWeaverLabel_2
            app.VoltageWeaverLabel_2 = uilabel(app.UIFigure);
            app.VoltageWeaverLabel_2.HorizontalAlignment = 'center';
            app.VoltageWeaverLabel_2.FontName = 'Baskerville Old Face';
            app.VoltageWeaverLabel_2.FontSize = 70;
            app.VoltageWeaverLabel_2.FontWeight = 'bold';
            app.VoltageWeaverLabel_2.FontColor = [0.149 0.149 0.149];
            app.VoltageWeaverLabel_2.Position = [455 613 459 93];
            app.VoltageWeaverLabel_2.Text = 'Voltage Weaver';

            % Create CapacitanceFEditFieldLabel
            app.CapacitanceFEditFieldLabel = uilabel(app.UIFigure);
            app.CapacitanceFEditFieldLabel.HorizontalAlignment = 'right';
            app.CapacitanceFEditFieldLabel.FontName = 'Baskerville Old Face';
            app.CapacitanceFEditFieldLabel.FontSize = 16;
            app.CapacitanceFEditFieldLabel.FontWeight = 'bold';
            app.CapacitanceFEditFieldLabel.Enable = 'off';
            app.CapacitanceFEditFieldLabel.Position = [79 112 107 22];
            app.CapacitanceFEditFieldLabel.Text = 'Capacitance (F):';

            % Create CapacitanceEditField
            app.CapacitanceEditField = uieditfield(app.UIFigure, 'numeric');
            app.CapacitanceEditField.FontName = 'Baskerville Old Face';
            app.CapacitanceEditField.FontSize = 16;
            app.CapacitanceEditField.FontWeight = 'bold';
            app.CapacitanceEditField.Enable = 'off';
            app.CapacitanceEditField.Position = [201 112 100 22];
            app.CapacitanceEditField.Value = 0.0001;

            % Create Image
            app.Image = uiimage(app.UIFigure);
            app.Image.Position = [463 -85 508 508];
            app.Image.ImageSource = fullfile(pathToMLAPP, 'Circuit.png');

            % Create Image2
            app.Image2 = uiimage(app.UIFigure);
            app.Image2.Position = [-109 518 447 282];
            app.Image2.ImageSource = fullfile(pathToMLAPP, 'Circuit 2.png');

            % Create CircuitParametersLabel
            app.CircuitParametersLabel = uilabel(app.UIFigure);
            app.CircuitParametersLabel.FontName = 'Baskerville Old Face';
            app.CircuitParametersLabel.FontSize = 35;
            app.CircuitParametersLabel.FontWeight = 'bold';
            app.CircuitParametersLabel.FontColor = [1 1 1];
            app.CircuitParametersLabel.Position = [113 293 266 46];
            app.CircuitParametersLabel.Text = 'Circuit Parameters';

            % Create CircuitParametersLabel_2
            app.CircuitParametersLabel_2 = uilabel(app.UIFigure);
            app.CircuitParametersLabel_2.FontName = 'Baskerville Old Face';
            app.CircuitParametersLabel_2.FontSize = 35;
            app.CircuitParametersLabel_2.FontWeight = 'bold';
            app.CircuitParametersLabel_2.Position = [116 292 266 46];
            app.CircuitParametersLabel_2.Text = 'Circuit Parameters';

            % Create StageTextAreaLabel
            app.StageTextAreaLabel = uilabel(app.UIFigure);
            app.StageTextAreaLabel.HorizontalAlignment = 'right';
            app.StageTextAreaLabel.FontName = 'Baskerville Old Face';
            app.StageTextAreaLabel.FontSize = 22;
            app.StageTextAreaLabel.FontWeight = 'bold';
            app.StageTextAreaLabel.Position = [802 491 50 29];
            app.StageTextAreaLabel.Text = 'Stage';

            % Create StageTextArea
            app.StageTextArea = uitextarea(app.UIFigure);
            app.StageTextArea.Editable = 'off';
            app.StageTextArea.HorizontalAlignment = 'center';
            app.StageTextArea.FontName = 'Baskerville Old Face';
            app.StageTextArea.FontSize = 18;
            app.StageTextArea.FontWeight = 'bold';
            app.StageTextArea.BackgroundColor = [0.7098 0.8863 1];
            app.StageTextArea.Position = [686 457 283 36];
            app.StageTextArea.Value = {'Stage 1: Ready for Input'};

            % Create Image3_2
            app.Image3_2 = uiimage(app.UIFigure);
            app.Image3_2.ScaleMethod = 'stretch';
            app.Image3_2.Position = [650 391 354 225];
            app.Image3_2.ImageSource = fullfile(pathToMLAPP, 'border.png');

            % Create UpdatePlot
            app.UpdatePlot = uibutton(app.UIFigure, 'state');
            app.UpdatePlot.ValueChangedFcn = createCallbackFcn(app, @UpdatePlotValueChanged, true);
            app.UpdatePlot.Text = 'Update Plot';
            app.UpdatePlot.FontName = 'Baskerville Old Face';
            app.UpdatePlot.FontSize = 16;
            app.UpdatePlot.FontWeight = 'bold';
            app.UpdatePlot.Position = [779 416 100 27];

            % Create SmoothingCapacitorSwitchLabel
            app.SmoothingCapacitorSwitchLabel = uilabel(app.UIFigure);
            app.SmoothingCapacitorSwitchLabel.HorizontalAlignment = 'center';
            app.SmoothingCapacitorSwitchLabel.FontName = 'Baskerville Old Face';
            app.SmoothingCapacitorSwitchLabel.FontSize = 16;
            app.SmoothingCapacitorSwitchLabel.FontWeight = 'bold';
            app.SmoothingCapacitorSwitchLabel.Position = [83 74 139 22];
            app.SmoothingCapacitorSwitchLabel.Text = 'Smoothing Capacitor';

            % Create SmoothingCapacitorSwitch
            app.SmoothingCapacitorSwitch = uiswitch(app.UIFigure, 'slider');
            app.SmoothingCapacitorSwitch.ValueChangedFcn = createCallbackFcn(app, @SmoothingCapacitorSwitchValueChanged, true);
            app.SmoothingCapacitorSwitch.FontName = 'Baskerville Old Face';
            app.SmoothingCapacitorSwitch.FontSize = 16;
            app.SmoothingCapacitorSwitch.FontWeight = 'bold';
            app.SmoothingCapacitorSwitch.Position = [264 75 45 20];

            % Create ComponentStressPanel
            app.ComponentStressPanel = uipanel(app.UIFigure);
            app.ComponentStressPanel.TitlePosition = 'centertop';
            app.ComponentStressPanel.Title = 'Component Stress Panel';
            app.ComponentStressPanel.BackgroundColor = [0.7098 0.8902 1];
            app.ComponentStressPanel.FontName = 'Baskerville Old Face';
            app.ComponentStressPanel.FontWeight = 'bold';
            app.ComponentStressPanel.FontSize = 16;
            app.ComponentStressPanel.Position = [1020 59 309 232];

            % Create DiodeLampLabel
            app.DiodeLampLabel = uilabel(app.ComponentStressPanel);
            app.DiodeLampLabel.HorizontalAlignment = 'right';
            app.DiodeLampLabel.FontName = 'Baskerville Old Face';
            app.DiodeLampLabel.FontSize = 16;
            app.DiodeLampLabel.FontWeight = 'bold';
            app.DiodeLampLabel.Position = [53 170 49 22];
            app.DiodeLampLabel.Text = 'Diode ';

            % Create DiodeLamp
            app.DiodeLamp = uilamp(app.ComponentStressPanel);
            app.DiodeLamp.Position = [117 170 20 20];

            % Create CapacitorLampLabel
            app.CapacitorLampLabel = uilabel(app.ComponentStressPanel);
            app.CapacitorLampLabel.HorizontalAlignment = 'right';
            app.CapacitorLampLabel.FontName = 'Baskerville Old Face';
            app.CapacitorLampLabel.FontSize = 16;
            app.CapacitorLampLabel.FontWeight = 'bold';
            app.CapacitorLampLabel.Position = [163 170 66 22];
            app.CapacitorLampLabel.Text = 'Capacitor';

            % Create CapacitorLamp
            app.CapacitorLamp = uilamp(app.ComponentStressPanel);
            app.CapacitorLamp.Position = [244 170 20 20];

            % Create ResistorLampLabel
            app.ResistorLampLabel = uilabel(app.ComponentStressPanel);
            app.ResistorLampLabel.HorizontalAlignment = 'right';
            app.ResistorLampLabel.FontName = 'Baskerville Old Face';
            app.ResistorLampLabel.FontSize = 16;
            app.ResistorLampLabel.FontWeight = 'bold';
            app.ResistorLampLabel.Position = [108 132 56 22];
            app.ResistorLampLabel.Text = 'Resistor';

            % Create ResistorLamp
            app.ResistorLamp = uilamp(app.ComponentStressPanel);
            app.ResistorLamp.Position = [179 132 20 20];

            % Create StressStatusTextAreaLabel
            app.StressStatusTextAreaLabel = uilabel(app.ComponentStressPanel);
            app.StressStatusTextAreaLabel.HorizontalAlignment = 'right';
            app.StressStatusTextAreaLabel.FontName = 'Baskerville Old Face';
            app.StressStatusTextAreaLabel.FontSize = 20;
            app.StressStatusTextAreaLabel.FontWeight = 'bold';
            app.StressStatusTextAreaLabel.Position = [105 101 102 27];
            app.StressStatusTextAreaLabel.Text = 'Stress Status';

            % Create StressStatusTextArea
            app.StressStatusTextArea = uitextarea(app.ComponentStressPanel);
            app.StressStatusTextArea.HorizontalAlignment = 'center';
            app.StressStatusTextArea.FontName = 'Baskerville Old Face';
            app.StressStatusTextArea.FontSize = 18;
            app.StressStatusTextArea.FontWeight = 'bold';
            app.StressStatusTextArea.BackgroundColor = [0.7098 0.8902 1];
            app.StressStatusTextArea.Position = [26 20 260 80];
            app.StressStatusTextArea.Value = {'All components within safe limits'};

            % Create StressAnalysisLabel
            app.StressAnalysisLabel = uilabel(app.UIFigure);
            app.StressAnalysisLabel.HorizontalAlignment = 'center';
            app.StressAnalysisLabel.FontName = 'Baskerville Old Face';
            app.StressAnalysisLabel.FontSize = 40;
            app.StressAnalysisLabel.FontWeight = 'bold';
            app.StressAnalysisLabel.FontColor = [1 1 1];
            app.StressAnalysisLabel.Position = [1047 301 238 53];
            app.StressAnalysisLabel.Text = 'Stress Analysis';

            % Create StressAnalysisLabel_2
            app.StressAnalysisLabel_2 = uilabel(app.UIFigure);
            app.StressAnalysisLabel_2.HorizontalAlignment = 'center';
            app.StressAnalysisLabel_2.FontName = 'Baskerville Old Face';
            app.StressAnalysisLabel_2.FontSize = 40;
            app.StressAnalysisLabel_2.FontWeight = 'bold';
            app.StressAnalysisLabel_2.Position = [1050 303 238 53];
            app.StressAnalysisLabel_2.Text = 'Stress Analysis';

            % Create Image5
            app.Image5 = uiimage(app.UIFigure);
            app.Image5.Position = [908 437 509 317];
            app.Image5.ImageSource = fullfile(pathToMLAPP, 'Circuit 3.png');

            % Create Image3_3
            app.Image3_3 = uiimage(app.UIFigure);
            app.Image3_3.ScaleMethod = 'stretch';
            app.Image3_3.Position = [984 26 383 351];
            app.Image3_3.ImageSource = fullfile(pathToMLAPP, 'border.png');

            % Create SaveSimulationButton
            app.SaveSimulationButton = uibutton(app.UIFigure, 'push');
            app.SaveSimulationButton.ButtonPushedFcn = createCallbackFcn(app, @SaveSimulationButtonPushed, true);
            app.SaveSimulationButton.FontName = 'Times New Roman';
            app.SaveSimulationButton.FontSize = 16;
            app.SaveSimulationButton.FontWeight = 'bold';
            app.SaveSimulationButton.Position = [1041 461 243 28];
            app.SaveSimulationButton.Text = 'Save Simulation';

            % Create OpenLoadSimulationButton
            app.OpenLoadSimulationButton = uibutton(app.UIFigure, 'push');
            app.OpenLoadSimulationButton.ButtonPushedFcn = createCallbackFcn(app, @OpenLoadSimulationButtonPushed, true);
            app.OpenLoadSimulationButton.FontName = 'Times New Roman';
            app.OpenLoadSimulationButton.FontSize = 16;
            app.OpenLoadSimulationButton.FontWeight = 'bold';
            app.OpenLoadSimulationButton.Position = [1040 415 244 28];
            app.OpenLoadSimulationButton.Text = 'Open/ Load Simulation';

            % Show the figure after all components are created
            app.UIFigure.Visible = 'on';
        end
    end

    % App creation and deletion
    methods (Access = public)

        % Construct app
        function app = Assignment

            % Create UIFigure and components
            createComponents(app)

            % Register the app with App Designer
            registerApp(app, app.UIFigure)

            if nargout == 0
                clear app
            end
        end

        % Code that executes before app deletion
        function delete(app)

            % Delete UIFigure when app is deleted
            delete(app.UIFigure)
        end
    end
end