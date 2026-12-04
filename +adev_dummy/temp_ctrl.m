% Date: 2026.11.20
% Author: A. V. Deyneka, A. F. Vakulenko
% Licensed after GNU GPL v3
%
% ----INFO----:
% <Class for instrument control>
% Manufacturer: https://cryotel.ru/
% Model: Temp controller TC311
% Description: Single channel temperature controller
%
% ------------

% TODO:
% 1) Update override function drafts
% 2) 
% 3) Add hardware description
% 4)


classdef temp_ctrl < aDevice & adev_traits.Temp_ctrl_traits
    properties (Access = private)
        setpoint_kelvin_data = 295.15;
        ramp_target_kelvin_data = 305;
        ramp_rate_data = 2;
        heater_mode_status = false;
        actual_temp_data = 296;
    end

    methods (Access = public)
        function obj = temp_ctrl(COM_port)
            arguments
                COM_port = [];
            end
            [~, Full_address] = con_utils.VISA_parse_COM_string(COM_port);
            obj@aDevice(Connector_empty());
            disp(['TController Cryotel TC311 connected at port: ' char(Full_address)])
        end

        function resp_str = get_IDN(obj)
            resp_str = "DUMMY Temp Controller";
        end

    end



    
    methods (Access = protected)

        function set_setpoint_override(obj, setpoint_kelvin)
            arguments
                obj adev_dummy.temp_ctrl
                setpoint_kelvin (1,1) double
            end
            obj.setpoint_kelvin_data = setpoint_kelvin;
        end

        % NOTE: this function is unavailable
        function set_ramp_target_override(obj, ramp_target_kelvin)
            arguments
                obj adev_dummy.temp_ctrl
                ramp_target_kelvin (1,1) double
            end
            obj.ramp_target_kelvin_data = ramp_target_kelvin;
        end

        % NOTE: this function is unavailable
        function set_ramp_rate_override(obj, ramp_rate)
            arguments
                obj adev_dummy.temp_ctrl
                ramp_rate (1,1) double
            end
            obj.ramp_rate_data = ramp_rate;
        end

        function setpoint = get_setpoint_kelvin_override(obj)
            arguments
                obj adev_dummy.temp_ctrl
            end
            setpoint = obj.setpoint_kelvin_data; % [K]
        end

        function ramp_target = get_ramp_target_kelvin_override(obj)
            arguments
                obj adev_dummy.temp_ctrl
            end
            ramp_target = obj.ramp_target_kelvin_data; % [K]
        end

        function ramp_rate = get_ramp_rate_override(obj)
            arguments
                obj adev_dummy.temp_ctrl
            end
            ramp_rate = obj.ramp_rate_data;
        end

        function Temp = get_actual_temp_override(obj)
            arguments
                obj adev_dummy.temp_ctrl
            end
            temp_array = obj.actual_temp_data + rand(1, 1)/10;
            Temp = temp_array(1);
        end

        function set_active_override(obj, status)
            arguments
                obj adev_dummy.temp_ctrl
                status (1,1) logical
            end
            obj.heater_mode_status = status;
        end

    end


end



