classdef handle < handle & matlab.mixin.indexing.RedefinesParen
    %HANDLE A handle wrapper for numeric arrays
    %   The handle class provides a handle-based wrapper around numeric arrays,
    %   allowing them to be passed by reference rather than by value. This is
    %   useful for large arrays where copying data should be avoided.
    %
    %   Properties:
    %      dataType - String representing the type of data stored (e.g., 'double')
    %      array    - The actual numeric array being wrapped (private)
    %
    %   Example:
    %      % Create a handle wrapper for a double array
    %      h = data.handle(rand(100));
    %
    %      % Create an empty handle of specific type
    %      h = data.handle('single');
    %
    %      % Modify the array through the handle
    %      h(1:10) = zeros(10,1);
    %
    %   See also DATA
    
	properties (GetAccess = public, SetAccess = immutable)
		dataType(1,1)	string  % Type of the stored data
	end

	properties (Access = private)
		array   % The wrapped numeric array
	end

	methods
		function this = handle (value)
            %HANDLE Construct a new handle object
            %   H = HANDLE(VALUE) creates a handle wrapper for a numeric array
            %   H = HANDLE(TYPE) creates an empty handle for specified data type
            %
            %   Input arguments:
            %      VALUE - Numeric array to wrap, or
            %      TYPE  - String specifying data type (e.g., 'double', 'single')
            %
            %   The constructor either wraps an existing numeric array or
            %   creates an empty array of the specified type.
            
			if isnumeric(value)
				this.dataType = class(value);
				this.array = value;
			else
				mustBeNonzeroLengthText(value);
				this.dataType = value;
				this.array = eval(value + ".empty");
			end
		end
	end

	methods (Access = protected)
		function varargout = parenReference (this, indexOp)
			this = this.array.(indexOp(1));
			if isscalar(indexOp)
				varargout{1} = this;
			else
				% Syntax for forwarding indexing operations
				[varargout{1:nargout}] = this.(indexOp(2:end));
			end
		end

		function this = parenAssign (this, indexOp, varargin)
			if isscalar(indexOp)
				assert(nargin==3);
				%mustBeA(varargin{1}, this.dataType);
				this.array.(indexOp) = varargin{1};
			else
				el = this.array.(indexOp(1));
				[el.(indexOp(2:end))] = varargin{:};
				%mustBeA(varargin{1}, this.dataType);
				this.array.(indexOp(1)) = el;
			end
		end

		function n = parenListLength (this, indexOp, ctx)
			if numel(indexOp) <= 1
				n = 1;
			else
				containedObj = this.(indexOp(1));
				n = listLength(containedObj, indexOp(2:end), ctx);
			end
		end

		function this = parenDelete (this, indexOp)
			this.array.(indexOp) = [];
		end
	end

	methods (Access = public, Sealed)
		function flag = isnumeric (this)
            %ISNUMERIC True for numeric array handles
            %   FLAG = ISNUMERIC(H) returns true if H contains a numeric array
            
			flag = isnumeric(this.array);
		end

		function flag = isinteger (this)
            %ISINTEGER True for integer array handles
            %   FLAG = ISINTEGER(H) returns true if H contains an integer array
            
			flag = isinteger(this.array);
		end

		function out = values (this)
            %VALUES Get the wrapped array
            %   A = VALUES(H) returns the actual numeric array wrapped by handle H
            %
            %   This method provides direct access to the underlying array.
            
			out = this.array;
		end

		function out = cat (dim, varargin)
            %CAT Concatenate handle arrays
            %   C = CAT(DIM, A, B, ...) concatenates the arrays in the
            %   handle objects along the dimension DIM. The arrays can be
            %   handle objects or numeric arrays.
            %
            %   Input:
            %      DIM - Dimension along which to concatenate
            %      A,B,... - Handle objects or numeric arrays to concatenate
            %
            %   Output:
            %      C - New handle object containing concatenated array
            
			numCatArrays = nargin-1;
			newArgs = cell(numCatArrays,1);
			for ix = 1:numCatArrays
				if isa(varargin{ix}, 'data.handle')
					newArgs{ix} = varargin{ix}.array;
				else
					newArgs{ix} = varargin{ix};
				end
			end
			out = data.handle(cat(dim, newArgs{:}));
		end

		function varargout = size (this, varargin)
			[varargout{1:nargout}] = size(this.array, varargin{:});
		end

		function that = ctranspose (this)
			that = data.handle(ctranspose(this.array));
		end

		function that = transpose (this)
			that = data.handle(ctranspose(this.array));
		end

		function that = permute (this, order)
			that = data.handle(permute(this.array, order));
		end

		function that = repmat (this, varargin)
			that = data.handle(repmat(this.array, varargin{:}));
		end

		function that = reshape (this, varargin)
			that = data.handle(reshape(this.array, varargin{:}));
		end
	end

	methods (Static, Access = public)
		function this = empty (varargin)
			this = data.handle(double.empty(varargin{:}));
		end
	end
end