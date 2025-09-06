classdef cache < data
    %CACHE A lazy-loading data cache class
    %   The cache class provides a mechanism for lazy loading of data using a
    %   function handle. Data is only loaded when first accessed and then
    %   stored in memory for subsequent accesses.
    %
    %   Properties:
    %      dataFunc   - Function handle that returns the data when called
    %      cachedData - Internally stored data (loaded on demand)
    %
    %   Example:
    %      % Create a cache that loads data from a function
    %      loader = @(x) rand(x.dim);  % Function that generates random data
    %      c = data.cache(loader, [100 100]);
    %
    %      % Data is loaded only when accessed
    %      value = c(1:10, 1:10);  % First access triggers loading
    %
    %   See also DATA, BUFFER
    
	properties (GetAccess = private, SetAccess = immutable)
		dataFunc    % Function handle that returns the data
	end
	
	properties (Access = private, Transient)
		cachedData  % Storage for the cached data
	end
	
	methods
		function this = cache (dataFunc, dim, dataType, readOnly)
            %CACHE Construct a new cache object
            %   C = CACHE(DATAFUNC) creates a cache using the specified data loader function
            %   C = CACHE(DATAFUNC, DIM) specifies the dimensions of the data
            %   C = CACHE(DATAFUNC, DIM, DATATYPE) specifies the data type
            %   C = CACHE(DATAFUNC, DIM, DATATYPE, READONLY) specifies read-only status
            %
            %   Input arguments:
            %      DATAFUNC  - Function handle that returns data when called with cache object
            %      DIM      - Size vector specifying data dimensions (default: [1 1])
            %      DATATYPE - Data type of the cache (default: double)
            %      READONLY - Logical flag for read-only access (default: false)
            %
            %   The DATAFUNC should accept one argument (the cache object) and return
            %   data matching the specified dimensions and type.
            %
            %   See also DATA, DATATYPE
            
			arguments
				dataFunc(1,1)	function_handle
				dim(1,:)		double {mustBeInteger, mustBeNonnegative, mustBeNonempty} = [1 1]
				dataType(1,1)	datatype = datatype.Double
				readOnly(1,1)	logical = false
			end
			
			this = this@data(dim, dataType, readOnly);
			this.dataFunc = dataFunc;
		end
	end
	
	methods (Access = protected)
		function flushDataSource (this)
            %FLUSHDATASOURCE Clear the cached data
            %   Forces the cache to reload data on next access
            
			this.cachedData = [];
		end
		
		function data = getData (this, subs)
            %GETDATA Get data from the cache
            %   DATA = GETDATA(OBJ, SUBS) retrieves data from the cache,
            %   loading it if necessary, using the specified subscripts
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array
            
			loadData(this);
			data = this.cachedData(subs{:});
		end
		
		function setData (this, subs, data)
            %SETDATA Set data in the cache
            %   SETDATA(OBJ, SUBS, DATA) stores data in the cache at the
            %   specified subscripts, loading the cache first if necessary
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %      DATA - Data to store
            
			loadData(this);
			this.cachedData(subs{:}) = data;
			dataChanged(this);
		end
	end
	
	methods (Access = private)
		function loadData (this)
            %LOADDATA Load data into the cache if not already loaded
            %   Internal method that ensures data is loaded into the cache
            %   by calling the data function if the cache is empty
            
			if isempty(this.cachedData)
				this.cachedData = this.dataFunc(this);
			end
		end
	end
end