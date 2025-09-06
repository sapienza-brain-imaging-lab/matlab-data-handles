classdef buffer < data
    %BUFFER A data buffer class for storing numerical arrays in memory
    %   The buffer class provides a simple in-memory storage for numerical arrays
    %   with support for various data types and dimensions. It implements the data
    %   interface for consistent array access and manipulation.
    %
    %   Properties:
    %      dataBuffer - Internal storage for the numerical data
    %
    %   Example:
    %      % Create a 3x3 double buffer
    %      b = data.buffer([3 3], 'double');
    %      
    %      % Create a buffer from existing data
    %      data = rand(4,4);
    %      b = data.buffer(data);
    %
    %      % Create a read-only buffer
    %      b = data.buffer(data, true);
    %
    %   See also DATA
    
	properties (Access = private)
		dataBuffer
	end
	
	methods (Access = public)
		function this = buffer (varargin)
            %BUFFER Construct a new buffer object
            %   B = BUFFER() creates an empty 1x1 double buffer
            %   B = BUFFER(DATA) creates a buffer containing the DATA array
            %   B = BUFFER(DIMS, DATATYPE) creates a buffer of size DIMS with specified DATATYPE
            %   B = BUFFER(..., READONLY) creates a read-only buffer
            %
            %   Input arguments:
            %      DATA - Numerical array to store in buffer
            %      DIMS - Size vector specifying buffer dimensions
            %      DATATYPE - Data type of the buffer (default: double)
            %      READONLY - Logical flag for read-only access (default: false)
            %
            %   See also DATA, DATATYPE

			if ~isempty(varargin) && islogical(varargin{end})
				readOnly = varargin{end};
				varargin(end) = [];
			elseif ~isempty(varargin) && all(strcmpi(varargin{end}, 'readonly'))
				readOnly = true;
				varargin(end) = [];
			else
				readOnly = false;
			end
			if isempty(varargin)
				dim = [1 1];
				dt  = datatype.Double;
				val = 0;
			elseif isscalar(varargin)
				val = varargin{1};
				dt  = datatype(class(val));
				dim = size(val);
			else
				dim = varargin{1};
				dt  = varargin{2};
				val = [];
			end
				
			this = this@data(dim, dt, readOnly);
			if isempty(val)
				this.dataBuffer = zeros(this.dim, this.dataType.type);
			else
				this.dataBuffer = val;
			end
		end
	end
	
	methods (Access = protected)
		function data = getData (this, subs)
            %GETDATA Get data from the buffer
            %   DATA = GETDATA(OBJ, SUBS) retrieves data from the buffer using
            %   the specified subscripts
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array
            
			data = this.dataBuffer(subs{:});
		end
		
		function setData (this, subs, data)
            %SETDATA Set data in the buffer
            %   SETDATA(OBJ, SUBS, DATA) stores data in the buffer at the
            %   specified subscripts
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %      DATA - Data to store
            
			this.dataBuffer(subs{:}) = data;
			dataChanged(this);
		end
	end
end