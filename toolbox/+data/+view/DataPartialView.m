classdef DataPartialView < data.view.DataView
    %DATAPARTIALVIEW View class for accessing a partial section of data
    %   The DataPartialView class provides a view into a contiguous section
    %   of a data source, starting from a specified offset. This is useful
    %   for accessing segments of large arrays or streaming data.
    %
    %   Properties:
    %      offset - Starting position in the source data (in elements)
    %
    %   Example:
    %      % Create a large array
    %      a = data.buffer(rand(1000,1));
    %      % Create a view of 100 elements starting at position 500
    %      b = data.view.DataPartialView(a, 500, [100 1]);
    %
    %   See also DATA.VIEW.DATAVIEW, DATA.VIEW.DATASLICEVIEW
    
	properties (GetAccess = public, SetAccess = private)
		offset  % Starting position in source data
	end
	
	methods (Access = protected)
		function this = initialize (this, offset, dim)
            %INITIALIZE Initialize the partial view
            %   OBJ = INITIALIZE(OBJ, OFFSET, DIM) initializes the view with
            %   specified offset and dimensions
            %
            %   Input:
            %      OFFSET - Starting position in source data (in elements)
            %      DIM    - Dimensions of the view (optional)
            %
            %   The offset specifies the starting position in linear indices.
            %   If dimensions are not specified, uses remaining elements.
            
			arguments
				this			data.view.DataView
				offset(1,1)		double {mustBeInteger, mustBeNonnegative} = 0
				dim(1,:)		double {mustBeInteger, mustBeNonnegative} = []
			end
			
			if ~isempty(dim)
				this.dim = dim;
			end
			this.offset	= offset;
		end
		
		function checkSize (this)
			if this.offset + prod(this.dim) > prod(this.dataSource.dim)
				sourceTooSmall(this);
			end
		end
		
		function data = getData (this, subs)
            %GETDATA Get data from the partial view
            %   DATA = GETDATA(OBJ, SUBS) retrieves data from the view,
            %   accounting for the offset in the source data
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array
            
			[subs, siz] = checkSubscripts(this, subs, "indices");
			subs{1} = subs{1} + this.offset;
			data = getSourceData(this, subs, siz);
		end
		
		function setData (this, subs, data)
            %SETDATA Set data in the partial view
            %   SETDATA(OBJ, SUBS, DATA) writes data to the view,
            %   accounting for the offset in the source data
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %      DATA - Data to write
            
			subs = checkSubscripts(this, subs, "indices");
			subs{1} = subs{1} + this.offset;
			setSourceData(this, subs, data);
		end
	end
end