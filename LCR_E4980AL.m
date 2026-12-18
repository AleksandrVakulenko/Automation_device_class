% Date: 2026.04.20
% Author: Aleksandr Vakulenko
% Licensed after GNU GPL v3
%
% ----INFO----:
% <Class for instrument control>
% Manufacturer: Keysight
% Model: E4980
% Description: LCR meter
% 
% ------------
% Class Constructor argument may be GPIB address, serial number or empty
% Examples:
% Empty:
%   []
% Serial number: (types: <string/char>)
%   "MY54305367" 
% GPIB number: (types: any(?) numerical)
%   14 
% GPIB string: (types: <string/char>)
%   "GPIB14" 
%   "GPIB0::14"
%   "GPIB1::14"
%   "GPIB0::14::INSTR"

% TODO:
% 1) add option: response timeout and how many times it could be remeasured
% 

classdef LCR_E4980AL < aDevice & adev_traits.LCR_meter_traits
    properties(Access = private)
        Serial_number = [];
        Accuracy_level = [];
        % NOTE: Accuracy_level is a number (1, 2, 3, 4)
        % higher value means mote accurate but longer measurment
    end

    %--------------------------------PUBLIC--------------------------------
    methods (Access = public)
        function obj = LCR_E4980AL(GPIB_string)
            arguments
                GPIB_string = []
            end
            [visa_addr, SN] = con_utils.VISA_str2gpib(GPIB_string, "E4980AL", ...
                ["USB", "GPIB"]);
            obj@aDevice(Connector_VISA(visa_addr, 'timeout', 10));
            obj.Serial_number = SN;
            obj.Accuracy_level = 1;
            obj.set_accuracy_override(obj.Accuracy_level);
            obj.terminate();
        end
    
        function sn = get_serial_number(obj)
            if ~isempty(obj.Serial_number)
                sn = obj.Serial_number;
            else
                % FIXME: need update
                sn = 'undefined';
            end
        end

        function volt_out = set_volt(obj, volt_in)
            arguments
                obj
                volt_in {mustBeInRange(volt_in, 0, 2, "inclusive")}
            end
            obj.send_and_log([':VOLTage:LEVel ' num2str(volt_in)]);
            response = obj.query_and_log(':VOLTage:LEVel?');
            data = sscanf(response, '%f');
            volt_out = data(1);
        end

        function freq_out = set_freq(obj, freq_in)
            % NOTE: freq limit for model E4980AL
            arguments
                obj
                freq_in {mustBeInRange(freq_in, 19.9, 300001, "inclusive")}
            end
            if freq_in < 20
                freq_in = 20;
            end
            if freq_in > 300e3
                freq_in = 300e3;
            end
            obj.send_and_log([':FREQuency:CW ' num2str(freq_in)]);
            response = obj.query_and_log(':FREQuency:CW?');
            data = sscanf(response, '%f');
            freq_out = data(1);
        end

        function [A, B] = get_readings(obj)
            [A, B] = obj.get_query_AB(':FETCh:IMPedance:FORmatted?');
        end

        function [res_re, res_im] = get_res(obj)
            [res_re, res_im] = obj.get_query_AB(':FETCh:IMPedance:CORrected?');
        end


        function [cap_re, tan_d] = get_cap(obj, mode)
            arguments
                obj
                mode {mustBeMember(mode, ["series", "parallel"])} = "parallel"
            end
            if mode == "series"
                new_mode = "Cs-D";
            else
                new_mode = "Cp-D";
            end
            prev_mode = obj.get_measurment_function();
            if string(prev_mode) ~= string(mode2cmd(new_mode))
                obj.set_measurment_function(new_mode);
                [cap_re, tan_d] = obj.get_query_AB(':FETCh:IMPedance:FORmatted?');
                CMD = [':FUNCtion:IMPedance:TYPE ' char(prev_mode)];
                obj.send_and_log(CMD);
            else
                [cap_re, tan_d] = obj.get_query_AB(':FETCh:IMPedance:FORmatted?');
            end
        end


        function set_measurment_function(obj, mode)
            arguments
                obj
                mode {mustBeMember(mode, ["Cp-D", "Cp-Q", "Cp-G", "Cp-Rp", ...
                    "Cs-D", "Cs-Q", "Cs-Rs", "Lp-D", "Lp-Q", "Lp-G", ...
                    "Lp-Rp", "Ls-D", "Ls-Q", "Ls-Rs", "R-X", "Z-thd", ...
                    "Z-thr", "G-B", "Y-thd", "Y-thr", "Vdc-Idc", ...
                    "Lp-Rdc", "Ls-Rdc"])}
            end
            CMD_part = mode2cmd(mode);
            CMD = [':FUNCtion:IMPedance:TYPE ' char(CMD_part)];
            obj.send_and_log(CMD);
            pause(0.25)
        end

        function mode = get_measurment_function(obj)
            resp = obj.query_and_log(':FUNCtion:IMPedance?', "fast");
            mode = strtrim(resp);
        end

        function set_speed(obj, mode, count)
            % FIXME: find limit on count value
            % NOTE: "s", "m", "l" modes are legacy
            arguments
                obj
                mode string {mustBeMember(mode, ["s", "m", "l", ...
                    "short", "medium", "long"])} = "medium"
                count {mustBeInteger(count)} = 2;
            end
            if mode == "s"
                mode = "short";
            end
            if mode == "m"
                mode = "medium";
            end
            if mode == "l"
                mode = "long";
            end
            count = uint8(count);
            switch lower(mode)
                case "short"
                    CMD = [':APERture SHORt, ' num2str(count)];
                case "medium"
                    CMD = [':APERture MEDium, ' num2str(count)];
                case "long"
                    CMD = [':APERture LONG, ' num2str(count)];
                otherwise
                    error('unreachable')
            end
            obj.send_and_log(CMD);
        end

    end
    

    methods (Access = private)
        function [A, B] = get_query_AB(obj, CMD)
            response = obj.query_and_log(CMD, "fast");
            response = char(strtrim(response));
            if ~isempty(response)
                data = sscanf(response, '%f,%f');
                A = data(1);
                B = data(2);
            else
                error('Device does not response')
            end
        end

    end


    methods (Access = public)
        function initiate(obj)
            obj.set_measurment_function("Z-thd");
        end

        function terminate(obj)
            obj.set_volt(0); % FIXME: need test
            obj.set_freq(300e3);
        end
    end


    methods (Access = protected)
        function Freq_out = set_freq_override(obj, Freq)
            arguments
                obj LCR_E4980AL
                Freq double
            end
            Freq_out = obj.set_freq(Freq);
        end

        function Amp_out = set_amplitude_override(obj, Amp)
            arguments
                obj LCR_E4980AL
                Amp double
            end
            Amp_out = obj.set_volt(Amp);
        end
        
        function DC_bias_out = set_DC_bias_override(obj, DC_bias)
            arguments
                obj LCR_E4980AL
                DC_bias double = 0
            end
            % NOTE: this model could set only 0V, 1V, 2V of DC bias
            DC_bias_out = 0;
        end

        function set_accuracy_override(obj, Accuracy_level)
            arguments
                obj LCR_E4980AL
                Accuracy_level {mustBeMember(Accuracy_level, [1, 2, 3, 4])}
            end
            obj.Accuracy_level = Accuracy_level;
            % FIXME: need tests
            switch Accuracy_level
                case 1
                    obj.set_speed("short", 2);
                case 2
                    obj.set_speed("medium", 3);
                case 3
                    obj.set_speed("long", 4);
                case 4
                    obj.set_speed("long", 7);
            end
        end
        
        function Accuracy_level = get_accuracy_level_override(obj)
            arguments
                obj LCR_E4980AL
            end
            Accuracy_level = obj.Accuracy_level;
        end
        
		% NOTE: init_R_Phi_readings_override must be called befor this function
        function [R_abs, Phi_deg] = get_R_Phi_override(obj)
            arguments
                obj LCR_E4980AL
            end
            [R_abs, Phi_deg] = obj.get_readings();
        end
        
        function [Min_amp, Max_amp, Min_freq, Max_freq] = get_max_amp_and_freq_override(obj)
            arguments
                obj LCR_E4980AL
            end
            Min_amp = 0.0;
            Max_amp = 2+2e-9;
            Min_freq = 20;
            Max_freq = 300e3+2e-9;
        end

        function init_R_Phi_readings_override(obj)
            arguments
                obj LCR_E4980AL
            end
            obj.set_measurment_function("Z-thd");
        end
        
    end

end


%NOTE:
% list of functions
% CPD   -  "Cp-D"
% CPQ   -  "Cp-Q"
% CPG   -  "Cp-G"
% CPRP  -  "Cp-Rp"
% CSD   -  "Cs-D"
% CSQ   -  "Cs-Q"
% CSRS  -  "Cs-Rs"
% LPD   -  "Lp-D"
% LPQ   -  "Lp-Q"
% LPG   -  "Lp-G"
% LPRP  -  "Lp-Rp"
% LSD   -  "Ls-D"
% LSQ   -  "Ls-Q"
% LSRS  -  "Ls-Rs"
% RX    -  "R-X"
% ZTD   -  "Z-thd"
% ZTR   -  "Z-thr"
% GB    -  "G-B"
% YTD   -  "Y-thd"
% YTR   -  "Y-thr"
% VDID  -  "Vdc-Idc"

% LPRD  -  "Lp-Rdc" *1
% LSRD  -  "Ls-Rdc" *1
%
% *1: This can be set only when option 001, 030, 050, 100 or 200 is installed.


function CMD = mode2cmd(mode)
arguments
    mode {mustBeMember(mode, ["Cp-D", "Cp-Q", "Cp-G", "Cp-Rp", "Cs-D", ...
        "Cs-Q", "Cs-Rs", "Lp-D", "Lp-Q", "Lp-G", "Lp-Rp", "Ls-D", "Ls-Q", ...
        "Ls-Rs", "R-X", "Z-thd", "Z-thr", "G-B", "Y-thd", "Y-thr", ...
        "Vdc-Idc", "Lp-Rdc", "Ls-Rdc"])}
end

switch mode
    case "Cp-D"
        CMD = "CPD";
    case "Cp-Q"
        CMD = "CPQ";
    case "Cp-G"
        CMD = "CPG";
    case "Cp-Rp"
        CMD = "CPRP";
    case "Cs-D"
        CMD = "CSD";
    case "Cs-Q"
        CMD = "CSQ";
    case "Cs-Rs"
        CMD = "CSRS";
    case "Lp-D"
        CMD = "LPD";
    case "Lp-Q"
        CMD = "LPQ";
    case "Lp-G"
        CMD = "LPG";
    case "Lp-Rp"
        CMD = "LPRP";
    case "Ls-D"
        CMD = "LSD";
    case "Ls-Q"
        CMD = "LSQ";
    case "Ls-Rs"
        CMD = "LSRS";
    case "R-X"
        CMD = "RX";
    case "Z-thd"
        CMD = "ZTD";
    case "Z-thr"
        CMD = "ZTR";
    case "G-B"
        CMD = "GB";
    case "Y-thd"
        CMD = "YTD";
    case "Y-thr"
        CMD = "YTR";
    case "Vdc-Idc"
        CMD = "VDID";

    case "Lp-Rdc"
        CMD = "LPRD";
    case "Ls-Rdc"
        CMD = "LSRD";
    otherwise
        error('unreachable')
end
end

















