classdef DataView < data
    %DATAVIEW Base class for data view implementations
    %   DataView serves as the base class for all view implementations that
    %   provide different ways to access and manipulate underlying data sources.
    %   It implements common functionality for data access, type conversion,
    %   and event handling.
    %
    %   The concept of a "source" in this context refers to any data object
    %   that provides the actual data storage or generation. Sources can be:
    %   - data.buffer: In-memory storage
    %   - data.cache: Lazy-loaded storage
    %   - data.stream: Streaming data provider
    %   - other data views: Creating views of views is supported
    %
    %   Views maintain a reference to their source(s) and provide different
    %   ways to access or transform the source data without copying it. When
    %   the source data changes, all views of that data automatically update.
    %
    %   Properties:
    %      dataSource - The underlying data source object(s)
    %
    %   Events:
    %      DataChanged - Triggered when the underlying data changes
    %      ObjectBeingDestroyed - Triggered when the data source is destroyed
    %
    %   Example:
    %      % Create a view of an existing data source
    %      source = data.buffer(rand(10));
    %      view = data.view.DataView(source);
    %      view2 = copy(source);     % Another view of the same data
    %
    %      % Views update automatically when source changes
    %      source(1,1) = 0;          % Both view and view2 see this change
    %
    %      % Create a view with specific dimensions
    %      view3 = data.view.DataView(source, [2 5]);
    %
    %   See also DATA, DATA.BUFFER, DATA.CACHE, DATA.STREAM, DATA.HANDLE
    
	properties (GetAccess = public, SetAccess = protected)
		dataSource  % The underlying data source object(s)
	end
	
	properties (Access = private, Transient)
		listeners(1,:)		event.listener  % Event listeners for data source events
	end
	
	methods (Access = public)
		function this = DataView (varargin)
            %DATAVIEW Construct a new data view
            %   V = DATAVIEW(SOURCE) creates a view of the specified data source
            %   V = DATAVIEW(SOURCE, DIM) creates a view with specified dimensions
            %   V = DATAVIEW(SOURCE, DIM, DATATYPE) specifies the data type
            %   V = DATAVIEW(..., READONLY) makes the view read-only
            %
            %   Input arguments:
            %      SOURCE   - The data source to view
            %      DIM      - Dimensions for the view (optional)
            %      DATATYPE - Data type for the view (optional)
            %      READONLY - Logical flag for read-only access (optional)
            %
            %   The view maintains the same data as the source but may present
            %   it with different dimensions or data type.
            
			if ~isempty(varargin) && islogical(varargin{end})
				readOnly = varargin{end};
				varargin(end) = [];
			elseif ~isempty(varargin) && all(strcmpi(varargin{end}, 'readonly'))
				readOnly = true;
				varargin(end) = [];
			else
				readOnly = false;
			end
			if ~isempty(varargin) && isa(varargin{1}, 'data')
				dataSource = varargin{1};
				varargin(1) = [];
			else
				dataSource = data.buffer(varargin{:});
				varargin(:) = [];
			end
			this = this@data(dataSource.dim, dataSource.dataType, dataSource.readOnly);
			this.dataSource = dataSource;
			this.readOnly = this.readOnly || readOnly;
			this = initialize(this, varargin{:});
			checkSize(this);
			this = data.view.DataView.loadobj(this);
		end
		
		function delete (this)
			delete(this.listeners);
		end
	end
	
	methods (Access = protected)
		function this = initialize (this, dim, dataType)
            %INITIALIZE Initialize the data view
            %   OBJ = INITIALIZE(OBJ, DIM, DATATYPE) initializes the view with
            %   specified dimensions and data type
            %
            %   Input:
            %      DIM      - Dimensions for the view
            %      DATATYPE - Data type for the view
            %
            %   This method is called by the constructor and can be overridden
            %   by subclasses to perform additional initialization.
            
			arguments
				this			data.view.DataView
				dim(1,:)		double {mustBeInteger, mustBeNonnegative} = []
				dataType(1,1)	datatype = this.dataType
			end
			
			if ~isempty(dim)
				this.dim = dim;
			end
			this.dataType = dataType;
		end
		
		function checkSize (this)
			assert(prod(this.dim) == prod(this.dataSource.dim), ...
				"The dimensions specified for this DataView are not compatible with the underlying DataSource.");
		end
		
		function flushDataSource (this)
			if iscell(this.dataSource)
				this.dataSource = cellfun(@flush, this.dataSource, 'UniformOutput', false);
			else
				this.dataSource = flush(this.dataSource);
			end
		end
		
		function data = getData (this, subs)
            %GETDATA Get data from the view
            %   DATA = GETDATA(OBJ, SUBS) retrieves data from the view using
            %   the specified subscripts
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array
            %
            %   This method validates the subscripts and retrieves the data
            %   from the underlying source.
            
			[subs, siz] = checkSubscripts(this, subs, "indices");
			data = getSourceData(this, subs, siz);
		end
		
		function setData (this, subs, data)
            %SETDATA Set data in the view
            %   SETDATA(OBJ, SUBS, DATA) writes data to the view at the
            %   specified subscripts
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %      DATA - Data to write
            %
            %   This method validates the subscripts and writes the data
            %   to the underlying source.
            
			subs = checkSubscripts(this, subs, "indices");
			setSourceData(this, subs, data);
		end
	end
	
	methods (Access = protected, Sealed)
		function data = getSourceData (this, subs, siz)
            %GETSOURCEDATA Get data from the underlying source
            %   DATA = GETSOURCEDATA(OBJ, SUBS, SIZ) retrieves data from the
            %   source object and ensures proper formatting.
            %
            %   Input:
            %      SUBS - Validated subscripts for data access
            %      SIZ  - Target size for output reshaping
            %
            %   Output:
            %      DATA - Retrieved and formatted data
            %
            %   This method:
            %   1. Retrieves data from the source using getData
            %   2. Reshapes the data to match the view's dimensions
            %   3. Converts data type if needed
            %
            %   This is a sealed method that implements the core data
            %   retrieval logic for all view classes.
            
			data = reshape(getData(this.dataSource, subs), siz);
			if ~isa(data, this.dataType.type)
				data = apply(this.dataType, data);
			end
		end
		
		function setSourceData (this, subs, data)
            %SETSOURCEDATA Write data to the underlying source
            %   SETSOURCEDATA(OBJ, SUBS, DATA) writes data to the source
            %   object after proper formatting.
            %
            %   Input:
            %      SUBS - Validated subscripts for data access
            %      DATA - Data to write to the source
            %
            %   This method:
            %   1. Flattens the input data to a column vector
            %   2. Writes to the source using setData
            %
            %   This is a sealed method that implements the core data
            %   writing logic for all view classes.
            
			setData(this.dataSource, subs, data(:));
		end
	end
	
	methods (Static)
		function this = loadobj (this)
			if iscell(this.dataSource)
				cellfun(@this.listenToSourceEvents, this.dataSource);
			else
				listenToSourceEvents(this, this.dataSource);
			end
		end
	end
	
	methods (Access = private)
		function listenToSourceEvents (this, source)
			this.listeners(end+1) = listener(source, 'ObjectBeingDestroyed', @(~,~)delete(this));
			this.listeners(end+1) = listener(source, 'DataChanged', @this.dataChanged);
		end
	end
end

