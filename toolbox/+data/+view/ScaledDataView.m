classdef ScaledDataView < data.view.DataView
    %SCALEDDATAVIEW View class for scaled data access
    %   The ScaledDataView class provides a view of data with linear scaling
    %   applied (y = mx + b). This is useful for unit conversions or data
    %   normalization without modifying the source data.
    %
    %   Properties:
    %      slope     - Multiplicative scaling factor (m in y = mx + b)
    %      intercept - Additive offset (b in y = mx + b)
    %
    %   The scaling is applied on read operations and inverted on write
    %   operations, ensuring the source data remains unchanged.
    %
    %   Example:
    %      % Create data in Celsius
    %      a = data.buffer(rand(10,1) * 100);
    %      % Create a view that converts to Fahrenheit (°F = °C * 1.8 + 32)
    %      b = data.view.ScaledDataView(a, 1.8, 32);
    %
    %   See also DATA.VIEW.DATAVIEW
    
	properties (GetAccess = public, SetAccess = public)
		slope(1,1)			double {mustBeReal, mustBeFinite} = 1     % Multiplicative scaling factor
		intercept(1,1)		double {mustBeReal, mustBeFinite} = 0     % Additive offset
	end
	
	methods (Access = protected)
		function this = initialize (this, slope, intercept, dim, dataType)
            %INITIALIZE Initialize the scaled view
            %   OBJ = INITIALIZE(OBJ, SLOPE, INTERCEPT, DIM, DATATYPE)
            %   initializes the view with specified scaling parameters
            %
            %   Input:
            %      SLOPE     - Multiplicative scaling factor (default: 1)
            %      INTERCEPT - Additive offset (default: 0)
            %      DIM       - Dimensions of the view (optional)
            %      DATATYPE  - Data type of the view (optional)
            %
            %   Note: Integer data types are automatically converted to double
            %   to prevent loss of precision in scaling operations.
            
			arguments
				this				data.view.DataView
				slope(1,1)			double {mustBeReal, mustBeFinite} = 1
				intercept(1,1)		double {mustBeReal, mustBeFinite} = 0
				dim(1,:)			double {mustBeInteger, mustBeNonnegative} = []
				dataType(1,1)		datatype = this.dataType
			end
			
			this.slope		= slope;
			this.intercept	= intercept;
			this.dataType	= dataType;
			if ~isempty(dim)
				this.dim = dim;
			end
			if this.dataType.integer
				this.dataType = datatype.Double;
			end
		end
		
		function data = getData (this, subs)
            %GETDATA Get scaled data from the view
            %   DATA = GETDATA(OBJ, SUBS) retrieves and scales data using
            %   the formula: output = input * slope + intercept
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved and scaled data array
            
			data = getData@data.view.DataView(this, subs) .* this.slope + this.intercept;
		end
		
		function setData (this, subs, data)
            %SETDATA Set data through the scaled view
            %   SETDATA(OBJ, SUBS, DATA) writes data after inverse scaling
            %   using the formula: input = (output - intercept) / slope
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %      DATA - Data to write (will be inverse-scaled)
            
			setData@data.view.DataView(this, subs, (data - this.intercept) ./ this.slope);
		end
	end
end