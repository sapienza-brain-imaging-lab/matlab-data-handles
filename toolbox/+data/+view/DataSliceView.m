classdef DataSliceView < data.view.DataView
    %DATASLICEVIEW View class for array slicing
    %   The DataSliceView class provides a view of a subset of an array,
    %   similar to MATLAB's array indexing. It allows accessing and
    %   manipulating a specific slice of the data without copying it.
    %
    %   Properties:
    %      subs - Cell array of subscripts defining the slice
    %
    %   Example:
    %      % Create a 10x10 array
    %      a = data.buffer(rand(10,10));
    %      % Create a view of rows 2:5 and columns 3:8
    %      b = data.view.DataSliceView(a, {2:5, 3:8});
    %
    %   See also DATA.VIEW.DATAVIEW
    
	properties (GetAccess = public, SetAccess = private)
		subs    % Subscripts defining the slice
	end
	
	methods (Access = protected)
		function this = initialize (this, subs)
            %INITIALIZE Initialize the slice view
            %   OBJ = INITIALIZE(OBJ, SUBS) initializes the view with
            %   specified subscripts that define the slice
            %
            %   Input:
            %      SUBS - Cell array of subscripts defining the slice
            %
            %   The subscripts can use any valid MATLAB indexing including
            %   ranges, logical indexing, and ':'.
            
			arguments
				this			data.view.DataView
				subs(1,:)		cell
			end
			
			[this.subs, this.dim] = checkSubscripts(this.dataSource, subs);
		end
		
		function checkSize (~)
		end
		
		function data = getData (this, subs)
            %GETDATA Get data from the slice
            %   DATA = GETDATA(OBJ, SUBS) retrieves data from the slice
            %   using the specified subscripts
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array
            
			[subs, siz] = sliceSubscripts(this, subs);
			data = getSourceData(this, subs, siz);
		end
		
		function setData (this, subs, data)
            %SETDATA Set data in the slice
            %   SETDATA(OBJ, SUBS, DATA) writes data to the slice at
            %   the specified subscripts
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %      DATA - Data to write
            
			subs = sliceSubscripts(this, subs);
			setSourceData(this, subs, data);
		end
		
		function [subs, siz] = sliceSubscripts (this, subs)
            %SLICESUBSCRIPTS Transform subscripts for slice access
            %   [SUBS, SIZ] = SLICESUBSCRIPTS(OBJ, SUBS) transforms the
            %   input subscripts to access the correct slice of the source
            %
            %   Input:
            %      SUBS - Original subscripts
            %
            %   Output:
            %      SUBS - Transformed subscripts
            %      SIZ  - Size of the resulting array
            
			[subs, siz] = checkSubscripts(this, subs, "grid");
			for i=1:length(subs)
				subs{i} = this.subs{i}(subs{i});
			end
			subs = {sub2ind(this.dataSource.dim, subs{:})};
		end
	end
end
