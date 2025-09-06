classdef ThresholdedDataView < data.view.DataView
    %THRESHOLDEDDATAVIEW View class for thresholded data access
    %   The ThresholdedDataView class provides a view of data where values
    %   below a specified threshold are replaced with NaN. This is useful
    %   for filtering out noise or unwanted low values while preserving
    %   the original data.
    %
    %   Properties:
    %      threshold - Value below which data is replaced with NaN
    %
    %   Example:
    %      % Create some noisy data
    %      a = data.buffer(rand(100,1));
    %      % Create a view that shows only values above 0.5
    %      b = data.view.ThresholdedDataView(a, 0.5);
    %      % Values below 0.5 will appear as NaN when accessed
    %
    %   See also DATA.VIEW.DATAVIEW, DATA.VIEW.SCALEDDATAVIEW
    
	properties (GetAccess = public, SetAccess = private)
		threshold(1,1)		= -Inf   % Threshold value for data filtering
	end
	
	methods (Access = protected)
		function this = initialize (this, threshold)
            %INITIALIZE Initialize the thresholded view
            %   OBJ = INITIALIZE(OBJ, THRESHOLD) initializes the view with
            %   the specified threshold value
            %
            %   Input:
            %      THRESHOLD - Value below which data is replaced with NaN
            %                 (default: -Inf)
            %
            %   The threshold must be a real, non-NaN value.
            
			arguments
				this				data.view.DataView
				threshold(1,1)		double {mustBeReal, mustBeNonNan} = -Inf
			end
			
			this.threshold = threshold;
		end
		
		function data = getData (this, subs)
            %GETDATA Get thresholded data from the view
            %   DATA = GETDATA(OBJ, SUBS) retrieves data and replaces values
            %   below the threshold with NaN
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array with sub-threshold values
            %            replaced by NaN
            
			data = getData@data.view.DataView(this, subs);
			data(data < this.threshold) = NaN;
		end
	end
end
