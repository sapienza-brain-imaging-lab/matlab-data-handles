classdef (Abstract) data < handle & matlab.mixin.indexing.RedefinesParen & matlab.mixin.indexing.RedefinesBrace
	%DATA Abstract base class for numeric array data handling
	%   The data class provides a common interface for handling numeric arrays
	%   with different storage and access patterns. It supports various data
	%   types, dimensions, and read/write operations.
	%
	%   Properties:
	%      dim      - Array dimensions [rows cols ...]
	%      dataType - Type of data stored (see DATATYPE class)
	%      readOnly - Flag indicating if data is read-only
	%
	%   Events:
	%      DataChanged - Triggered when data content changes
	%
	%   This is an abstract class. Use concrete implementations like:
	%      data.buffer - For in-memory storage
	%      data.cache  - For lazy-loaded data
	%      data.stream - For streaming data access
	%      data.handle - For wrapping existing arrays
	%
	%   See also DATATYPE, DATA.BUFFER, DATA.CACHE, DATA.STREAM, DATA.HANDLE

	properties (GetAccess = public, SetAccess = protected)
		dim(1,:)		double {mustBeInteger, mustBeNonnegative, mustBeNonempty} = [1 1]  % Array dimensions
		dataType(1,1)	datatype = datatype.Double    % Type of stored data
		readOnly(1,1)	logical = false               % Read-only access flag
	end

	events (ListenAccess = public, NotifyAccess = private)
		DataChanged    % Event triggered when data content changes
	end

	methods
		function this = data (dim, dataType, readOnly)
			%DATA Construct a new data object
			%   OBJ = DATA(DIM) creates a data object with specified dimensions
			%   OBJ = DATA(DIM, DATATYPE) also specifies the data type
			%   OBJ = DATA(DIM, DATATYPE, READONLY) specifies read-only status
			%
			%   Input:
			%      DIM      - Array dimensions (default: [1 1])
			%      DATATYPE - Data type (default: double)
			%      READONLY - Read-only flag (default: false)
			%
			%   This is an abstract class constructor, called by subclasses
			%   to initialize common properties.

			arguments
				dim(1,:)		double {mustBeInteger, mustBeNonnegative, mustBeNonempty} = [1 1]
				dataType(1,1)	datatype = datatype.Double
				readOnly(1,1)	logical = false
			end

			this.dim		= dim;
			this.dataType	= dataType;
			this.readOnly	= readOnly;
		end

		function set.dim (this, dim)
			%SET.DIM Set array dimensions
			%   This setter normalizes the dimension vector by:
			%   - Converting empty or all-ones to [1 1]
			%   - Converting scalar N to [N 1]
			%   - Removing trailing ones
			%
			%   The resulting dimensions will always have at least
			%   two elements and no trailing singleton dimensions.

			if isempty(dim) || all(dim == 1)
				dim = [1, 1];
			elseif isscalar(dim)
				dim(2) = 1;
			else
				j = find(dim ~= 1, 1, 'last');
				if j > 1
					dim(j+1:end) = [];
				end
			end
			this.dim = dim;
		end
	end

	methods (Access = public, Static)
		function this = empty (varargin)
			%EMPTY Create an empty data object
			%   OBJ = DATA.EMPTY creates an empty data object
			%   OBJ = DATA.EMPTY(M,N,...) creates an empty M-by-N-by-... array
			%
			%   This static method creates an empty data buffer with
			%   specified dimensions. The result is always of type double.
			%
			%   See also DATA.BUFFER

			val = double.empty(varargin{:});
			this = data.buffer(val);
		end
	end

	methods (Access = public, Sealed)
		function flag = isnumeric (~)
			%ISNUMERIC Test for numeric array
			%   FLAG = ISNUMERIC(OBJ) always returns true since all
			%   data objects contain numeric data

			flag = true;
		end

		function flag = isinteger (this)
			%ISINTEGER Test for integer data type
			%   FLAG = ISINTEGER(OBJ) returns true if the object's
			%   data type is an integer type
			%
			%   See also DATATYPE

			flag = this.dataType.integer;
		end

		function flush (this)
			%FLUSH   Purge temporary data.

			flushDataSource(this);
		end

		function [varargout] = size (this, ndim)
			%SIZE   Size of array.
			%   D = SIZE(X), for this-by-N matrix X, returns the two-element row vector
			%   D = [this,N] containing the number of rows and columns in the matrix.
			%   For N-D arrays, SIZE(X) returns a 1-by-N vector of dimension lengths.
			%   Trailing singleton dimensions are ignored.
			%
			%   [this,N] = SIZE(X) for matrix X, returns the number of rows and columns in
			%   X as separate output variables.
			%
			%   [this,that,M3,...,MN] = SIZE(X) for N>1 returns the sizes of the first N
			%   dimensions of the array X.  If the number of output arguments N does
			%   not equal NDIMS(X), then for:
			%
			%   N > NDIMS(X), SIZE returns ones in the "extra" variables, i.e., outputs
			%                 NDIMS(X)+1 through N.
			%   N < NDIMS(X), MN contains the product of the sizes of dimensions N
			%                 through NDIMS(X).
			%
			%   this = SIZE(X,DIM) returns the length of the dimension specified
			%   by the scalar DIM.  For example, SIZE(X,1) returns the number
			%   of rows. If DIM > NDIMS(X), this will be 1.
			%
			%   When SIZE is applied to a Java array, the number of rows
			%   returned is the length of the Java array and the number of columns
			%   is always 1.  When SIZE is applied to a Java array of arrays, the
			%   result describes only the top level array in the array of arrays.
			%
			%   Example:
			%   If
			%      X = rand(2,3,4);
			%   then
			%      d = size(X)              returns  d = [2 3 4]
			%      [m1,m2,m3,m4] = size(X)  returns  m1 = 2, m2 = 3, m3 = 4, m4 = 1
			%      [m,n] = size(X)          returns  m = 2, n = 12
			%      m2 = size(X,2)           returns  m2 = 3
			%
			%   See also LENGTH, NDIMS, NUMEL.

			d = this.dim;
			nout = min(nargout,1);
			if nargin > 1
				if ndim <= length(d)
					d = d(ndim);
				else
					d = 1;
				end
				varargout = {d};
			elseif nout <= 1
				varargout = {d};
			else
				if nout < length(d)
					d(nout) = prod(d(nout:end));
				elseif nout > length(d)
					d(end+1:nout) = 1;
				end
				varargout = num2cell(d);
			end
		end

		function that = ctranspose (this)
			%'   Complex conjugate transpose.
			%    X' is the complex conjugate transpose of X.
			%
			%    B = CTRANSPOSE(A) is called for the syntax A' (complex conjugate
			%    transpose) when A is an object.
			%
			%    See also TRANSPOSE.

			if length(this.dim) > 2
				error('MATLAB:transpose:NDArray', 'Transpose on ND array is not defined.');
			end
			that = permute(this, [2 1]);
		end

		function that = transpose (this)
			%.' Transpose.
			%   X.' is the non-conjugate transpose.
			%
			%   B = TRANSPOSE(A) is called for the syntax A.' when A is an object.
			%
			%   See also CTRANSPOSE, PERMUTE.

			if length(this.dim) > 2
				error('MATLAB:transpose:NDArray', 'Transpose on ND array is not defined.');
			end
			that = permute(this, [2 1]);
		end

		function that = reshape (this, varargin)
			%RESHAPE Reshape array.
			%   RESHAPE(X,this,N) returns the this-by-N matrix whose elements
			%   are taken columnwise from X.  An error results if X does
			%   not have this*N elements.
			%
			%   RESHAPE(X,this,N,P,...) returns an N-D array with the same
			%   elements as X but reshaped to have the size this-by-N-by-P-by-...
			%   this*N*P*... must be the same as PROD(SIZE(X)).
			%
			%   RESHAPE(X,[this N P ...]) is the same thing.
			%
			%   RESHAPE(X,...,[],...) calculates the length of the dimension
			%   represented by [], such that the product of the dimensions
			%   equals PROD(SIZE(X)). PROD(SIZE(X)) must be evenly divisible
			%   by the product of the known dimensions. You can use only one
			%   occurrence of [].
			%
			%   In general, RESHAPE(X,SIZ) returns an N-D array with the same
			%   elements as X but reshaped to the size SIZ.  PROD(SIZ) must be
			%   the same as PROD(SIZE(X)).
			%
			%   See also SQUEEZE, SHIFTDIM, COLON.

			narginchk(2,Inf);
			newdim = sizeArguments([0 0], prod(this.dim), varargin);
			if prod(double(newdim)) ~= prod(this.dim)
				error('MATLAB:getReshapeDims:notSameNumel', 'To RESHAPE the number of elements must not change.');
			end
			that = data.view.DataView(this, newdim);
		end

		function that = permute (this, order)
			%PERMUTE Permute array dimensions.
			%   B = PERMUTE(A,ORDER) rearranges the dimensions of A so that they
			%   are in the order specified by the vector ORDER.  The array produced
			%   has the same values as A but the order of the subscripts needed to
			%   access any particular element are rearranged as specified by ORDER.
			%   For an N-D array A, numel(ORDER)>=ndims(A). All the elements of
			%   ORDER must be unique.
			%
			%   PERMUTE and IPERMUTE are a generalization of transpose (.')
			%   for N-D arrays.
			%
			%   Example:
			%      a = rand(1,2,3,4);
			%      size(permute(a,[3 2 1 4])) % now it's 3-by-2-by-1-by-4.
			%
			%   See also IPERMUTE, CIRCSHIFT, SIZE.

			try
				that = data.view.PermutedDataView(this, order);
			catch err
				throwAsCaller(err);
			end
		end

		function that = repmat(this, m, n)
			%REPMAT Replicate and tile an array.
			%   B = repmat(A,this,N) creates a large matrix B consisting of an this-by-N
			%   tiling of copies of A. The size of B is [size(A,1)*this, size(A,2)*N].
			%   The statement repmat(A,N) creates an N-by-N tiling.
			%
			%   B = REPMAT(A,[this N]) accomplishes the same result as repmat(A,this,N).
			%
			%   B = REPMAT(A,[this N P ...]) tiles the array A to produce a
			%   multidimensional array B composed of copies of A. The size of B is
			%   [size(A,1)*this, size(A,2)*N, size(A,3)*P, ...].
			%
			%   REPMAT(A,this,N) when A is a scalar is commonly used to produce an this-by-N
			%   matrix filled with A's value and having A's CLASS. For certain values,
			%   you may achieve the same results using other functions. Namely,
			%      REPMAT(NAN,this,N)           is the same as   NAN(this,N)
			%      REPMAT(SINGLE(INF),this,N)   is the same as   INF(this,N,'single')
			%      REPMAT(INT8(0),this,N)       is the same as   ZEROS(this,N,'int8')
			%      REPMAT(UINT32(1),this,N)     is the same as   ONES(this,N,'uint32')
			%      REPMAT(EPS,this,N)           is the same as   EPS(ONES(this,N))
			%
			%   Example:
			%       repmat(magic(2), 2, 3)
			%       repmat(uint8(5), 2, 3)
			%
			%   Class support for input A:
			%      float: double, single
			%
			%   See also BSXFUN, MESHGRID, ONES, ZEROS, NAN, INF.

			if nargin < 2
				error('MATLAB:repmat:NotEnoughInputs', 'Requires at least 2 inputs.')
			end

			if nargin == 2
				if isscalar(m)
					numRepeats = [m m];
				else
					numRepeats = m;
				end
			else
				numRepeats = [m n];
			end
			if any(numRepeats == 0)
				that = data.view.DataView(numRepeats, this.dataType, this.readOnly);
			else
				matrixSize = this.dim;
				if length(numRepeats) > length(matrixSize)
					matrixSize = [matrixSize, ones(1, length(numRepeats) - length(matrixSize))];
				else
					numRepeats = [numRepeats, ones(1, length(matrixSize) - length(numRepeats))];
				end
				subs = cell(1, length(matrixSize));
				for i=1:length(matrixSize)
					ind = repmat(1:matrixSize(i), numRepeats(i), 1)';
					subs{i} = ind(:)';
				end
				that = data.view.DataSliceView(this, subs{:});
			end
		end

		function that = cat (dr, this)
			%CAT Concatenate arrays.
			%   CAT(DIM,A,B) concatenates the arrays A and B along
			%   the dimension DIM.
			%   CAT(2,A,B) is the same as [A,B].
			%   CAT(1,A,B) is the same as [A;B].
			%
			%   B = CAT(DIM,A1,A2,A3,A4,...) concatenates the input
			%   arrays A1, A2, etc. along the dimension DIM.
			%
			%   When used with comma separated list syntax, CAT(DIM,C{:}) or
			%   CAT(DIM,C.FIELD) is a convenient way to concatenate a cell or
			%   structure array containing numeric matrices into a single matrix.
			%
			%   Examples:
			%     a = magic(3); b = pascal(3);
			%     c = cat(4,a,b)
			%   produces a 3-by-3-by-1-by-2 result and
			%     s = {a b};
			%     for i=1:length(s),
			%       siz{i} = size(s{i});
			%     end
			%     sizes = cat(1,siz{:})
			%   produces a 2-by-2 array of size vectors.
			%
			%   See also NUM2CELL.

			arguments
				dr(1,1)		double {mustBeInteger, mustBePositive}
			end

			arguments (Repeating)
				this		data
			end

			if isscalar(this)
				that = this{1};
			else
				that = data.view.MultipleDataView(dr, this{:});
			end
		end

		function that = copy (this)
			%COPY Create a shallow copy of the data object
			%   THAT = COPY(THIS) creates a new data view that references
			%   the same underlying data without duplicating memory.
			%
			%   This is a shallow copy operation that creates a new view
			%   object pointing to the same data storage. Changes to the
			%   data through either object will affect both since they
			%   share the same underlying data.
			%
			%   Example:
			%      a = data.buffer(rand(10));
			%      b = copy(a);  % b and a share the same data
			%      b(1,1) = 0;   % modifies data in both a and b
			%
			%   For an independent copy, use:
			%      that = deepcopy(this)
			%
			%   See also DATA.VIEW.DATAVIEW, DATA/DEEPCOPY

			that = data.view.DataView(this);
			%that = data.buffer(value(this));
		end

		function that = deepcopy (this)
			%DEEPCOPY Create an independent copy of the data object
			%   THAT = DEEPCOPY(THIS) creates a new data buffer containing
			%   a complete copy of the data from THIS.
			%
			%   Unlike COPY, this method creates a new independent data buffer
			%   with its own memory allocation. Changes to either object will
			%   not affect the other.
			%
			%   Example:
			%      a = data.buffer(rand(10));
			%      b = deepcopy(a);  % b has its own copy of the data
			%      b(1,1) = 0;       % only modifies b, not a
			%
			%   See also DATA/COPY, DATA.BUFFER, VALUE

			that = data.buffer(value(this));
		end

		function val = value (this)
			%VALUE Convert a data handle to a numeric array
			%   V = VALUE(H) returns a numeric matrix containing a copy of
			%   all data stored in the data handle. The type and dimension
			%   of the resulting matrix depends on the data handle itself.

			val = getData(this, repmat({':'}, 1, ndims(this)));
		end

		function that = slice (this, subs)
			%SLICE Extract a slice from a data handle
			%   THAT = SLICE(THIS, I,J,K,...) creates a data view referencing
			%   a subset of the array referenced by THIS. Each index I,J,K can
			%   be a vector of indices or ':' for the entire dimension.
			%
			%   This method creates a view of a subset of the data without
			%   copying the data. The view updates automatically when the
			%   underlying data changes.
			%
			%   Example:
			%      a = data.buffer(magic(4));
			%      b = slice(a, 1:2, 3:4);  % References 2x2 corner of a
			%      c = slice(a, ':', 2);     % References entire 2nd column
			%
			%   See also DATA.VIEW.DATASLICEVIEW

			arguments
				this		data
			end

			arguments (Repeating)
				subs
			end

			narginchk(2,Inf);
			that = data.view.DataSliceView(this, subs);
		end

		function that = scale (this, varargin)
			%SCALE Create a scaled view of the data
			%   THAT = SCALE(THIS, SLOPE, INTERCEPT) creates a view where
			%   data is scaled by: output = input * slope + intercept
			%
			%   See also DATA.VIEW.SCALEDDATAVIEW

			that = data.view.ScaledDataView(this, varargin{:});
		end

		function that = threshold (this, varargin)
			%THRESHOLD Create a thresholded view of the data
			%   THAT = THRESHOLD(THIS, THRESHOLD) creates a view where
			%   values below the threshold are replaced with NaN
			%
			%   See also DATA.VIEW.THRESHOLDEDDATAVIEW

			that = data.view.ThresholdedDataView(this, varargin{:});
		end
	end

	methods (Access = protected, Sealed)
		function varargout = parenReference (this, indexOp)
			%PARENREFERENCE Implement parenthesis indexing
			%   Called for expressions like obj(i,j)
			%   Supports standard MATLAB array indexing syntax
			%
			%   This method is sealed and implements the core array
			%   access functionality for all data objects.

			if isscalar(indexOp)
				try
					varargout{1} = getData(this, indexOp.Indices);
				catch err
					throwAsCaller(err);
				end
			else
				throwAsCaller(MException('MATLAB:mir_paren_index_must_be_last', 'Error: ()-indexing must appear last in an index expression.'));
			end
		end

		function this = parenAssign (this, indexOp, varargin)
			%PARENASSIGN Implement parenthesis assignment
			%   Called for expressions like obj(i,j) = value
			%   Supports standard MATLAB array assignment syntax
			%
			%   This method is sealed and checks for read-only status
			%   before allowing any modifications to the data.
			%
			%   Throws an error if:
			%   - The object is read-only
			%   - The indexing operation is invalid
			%   - The assignment fails

			if isscalar(indexOp)
				assert(nargin==3);
				if this.readOnly
					throwAsCaller(MException('data:cantwrite', 'You don''t have write access to this matrix.'));
				end
				try
					setData(this, indexOp.Indices, varargin{1});
				catch err
					throwAsCaller(err);
				end
			else
				throwAsCaller(MException('MATLAB:mir_paren_index_must_be_last', 'Error: ()-indexing must appear last in an index expression.'));
			end
		end

		function n = parenListLength(this, indexOp, ctx)
			%PARENLISTLENGTH Get number of list elements
			%   N = PARENLISTLENGTH(OBJ, INDEXOP, CTX) returns the number
			%   of elements that would be returned by the indexing operation
			%
			%   This method is required for proper handling of multiple
			%   output arguments in assignment statements.

			if numel(indexOp) <= 2
				n = 1;
			else
				containedObj = this.(indexOp(1:2));
				n = listLength(containedObj, indexOp(3:end), ctx);
			end
		end

		function that = parenDelete (this, indexOp)
			%PARENDELETE Implement array element deletion
			%   THAT = PARENDELETE(THIS, INDEXOP) handles array element
			%   deletion operations like A(i,:) = []
			%
			%   Returns a new view with the specified elements removed.
			%   See removeElements for the actual implementation.

			try
				that = removeElements(this, indexOp.Indices);
			catch err
				throwAsCaller(err);
			end
		end

		function varargout = braceReference (this, indexOp)
            %BRACEREFERENCE Implement curly brace indexing
            %   Called for expressions like obj{i,j}
            %   Creates a view (reference) to a subset of the data
            %
            %   This method implements the curly brace syntax as an
            %   alternative to the slice() method. For example:
            %   A{1:2, :} is equivalent to slice(A, 1:2, ':')
            %
            %   Unlike parenthesis indexing A(i,j) which returns a copy,
            %   brace indexing A{i,j} returns a reference (view) to the data.
            %
            %   See also SLICE, DATA.VIEW.DATASLICEVIEW
            
			try
				varargout{1} = slice(this, indexOp(1).Indices{:});
			catch err
				throwAsCaller(err);
			end
			if length(indexOp) > 1
				[varargout{1:(max(1,nargout))}] = varargout{1}.(indexOp(2:end));
			end
		end

		function this = braceAssign (this, indexOp, varargin)
            %BRACEASSIGN Implement curly brace assignment
            %   Called for expressions like obj{i,j} = value
            %   Delegates to parenAssign since assignment behavior
            %   is the same for both indexing syntaxes
            %
            %   See also PARENASSIGN
            
			this = parenAssign(this, indexOp, varargin{:});
		end

		function n = braceListLength (this, indexOp, ctx)
            %BRACELISTLENGTH Get number of list elements for brace indexing
            %   N = BRACELISTLENGTH(OBJ, INDEXOP, CTX) returns the number
            %   of elements that would be returned by the brace indexing
            %   operation. Delegates to parenListLength since the behavior
            %   is the same for both indexing syntaxes.
            %
            %   See also PARENLISTLENGTH
            
			n = parenListLength(this, indexOp, ctx);
		end

		function [args, siz] = checkSubscripts (this, subs, convertToIndices)
			nsub = length(subs);
			d    = this.dim;
			d2   = [d, ones(1, nsub)];
			siz  = [d2(1:nsub-1), prod(double(d2(nsub:end)))];
			args = cell(1, nsub);
			for i=1:length(subs)
				if islogical(subs{i})
					subs{i} = find(subs{i});
				end
				if ischar(subs{i})
					if ~strcmp(subs{i},':')
						error('MATLAB:badsubscript', 'Subscript indices must either be real positive integers or logicals.');
					end
					args{i} = int32(1:siz(i));
				else
					args{i} = subs{i}(:)';
					try
						mustBeInteger(args{i});
						mustBePositive(args{i});
					catch
						error('MATLAB:badsubscript', 'Subscript indices must either be real positive integers or logicals.');
					end
					if any(args{i} > siz(i))
						error('MATLAB:badsubscript', 'Index exceeds matrix dimensions.');
					end
					args{i} = int32(args{i});
				end
			end
			args(length(d)+1:end) = [];
			if nsub == 1
				if isequal(subs{1}, ':')
					siz = [siz(1), 1];
				elseif isvector(subs{1}) && sum(d > 1) == 1    % Subscripts and data are vectors
					siz = ones(size(d));
					siz(find(d>1,1)) = length(subs{1});
				else
					siz = size(subs{1});
				end
				if nargin > 2 && convertToIndices == "grid"
					[args{1:length(siz)}] = ind2sub(d, args{1});
					args = cellfun(@int32, args, 'UniformOutput', false);
				end
			else
				siz = cellfun(@length, args);
				if isscalar(siz)
					siz = [siz, 1];
				end
				if nargin > 2
					[args{:}] = ndgrid(args{:});
					if length(siz) < length(d)
						args = {sub2ind(siz, args{:})};
						if convertToIndices == "grid"
							[args{1:length(d)}] = ind2sub(d, args{1});
							args = cellfun(@int32, args, 'UniformOutput', false);
						end
					else
						if convertToIndices == "indices"
							args = {sub2ind(d, args{:})};
							args = cellfun(@int32, args, 'UniformOutput', false);
						end
					end
				end
			end
		end

		function sourceTooSmall (~)
			%SOURCETOOSMALL Throw error for insufficient data
			%   Called when attempting to access more data than is
			%   available in the source. Throws a standardized error.

			error('data:source:toosmall', 'Data source is too small.');
		end

		function dataChanged (this, ~, ~)
			%DATACHANGED Notify data change event
			%   Called when the data content changes to notify listeners
			%   through the DataChanged event.

			notify(this, 'DataChanged');
		end
	end

	methods (Access = private)
		function that = removeElements (this, subs)
			targetDim = find(~cellfun(@(x)isequal(x,':'), subs));
			if length(targetDim) > 1
				error('MATLAB:badnullassign', 'A null assignment can have only one non-colon index.');
			end
			siz = this.dim;
			if isempty(targetDim)
				that = data.view.DataView(zeros(length(siz)), this.dataType, this.readOnly);
			else
				if isscalar(subs)
					mdim = find(siz > 1);
					if length(mdim) < 2
						tmp = subs{1};
						subs = repmat({':'}, size(subs));
						subs{mdim} = deleteSubscripts(tmp, siz(mdim));
					else
						this = reshape(this, 1, prod(siz));
						subs = [{':'}, {deleteSubscripts(subs{1}, prod(siz))}];
					end
				else
					if length(subs) < length(siz)
						siz = [siz(1:length(subs)-1), prod(siz(length(subs):end))];
						this = reshape(this, siz);
					end
					subs{targetDim} = deleteSubscripts(subs{targetDim}, siz(targetDim));
				end
				that = data.view.DataSliceView(this, subs);
			end
		end
	end

	methods (Access = protected, Abstract)
		%GETDATA Get data from source
		%   Must be implemented by subclasses to provide actual data access
		data = getData (this, subs)

		%SETDATA Set data in source
		%   Must be implemented by subclasses to provide actual data writing
		setData (this, subs, data)
	end

	methods (Access = protected)
		function flushDataSource (~)
			%FLUSHDATASOURCE Clear cached data
			%   Optional method that subclasses can override to implement
			%   cache clearing behavior. Default implementation does nothing.
		end
	end
end

function subs = deleteSubscripts (subs, dim)
	if isnumeric(subs) && isreal(subs)
		subs = subs(:)';
		if any(subs <= 0 | subs ~= round(subs))
			error('MATLAB:badsubscript', 'Subscript indices must either be real positive integers or logicals.');
		end
		if any(subs > dim)
			error('MATLAB:badsubscript', 'Index exceeds matrix dimensions.');
		end
		subs = int32(setdiff(1:dim, subs));
	else
		error('MATLAB:badsubscript', 'Subscript indices must either be real positive integers or logicals.');
	end
end

function [siz, dt] = sizeArguments (siz, oneCanBeEmpty, arg)
	try
		dt = datatype(arg{end});
		arg(end) = [];
	catch
		dt = datatype.Double;
	end
	if ~isempty(arg)
		if isscalar(arg)
			if ~isrow(arg{1})
				throwAsCaller(MException('MATLAB:checkDimRow:rowSize', 'Size vector must be a row vector with integer elements.'));
			end
		else
			if oneCanBeEmpty > 0
				empty = cellfun(@isempty, arg);
				if sum(empty) == 1
					try %#ok<TRYNC>
						total = [arg{:}];
						arg{find(empty,1)} = oneCanBeEmpty / prod(total);
					end
				end
			end
			if ~all(cellfun(@isscalar, arg))
				throwAsCaller(MException('MATLAB:checkDimScalar:scalarSize', 'Size arguments must be integer scalars.'));
			end
		end
		siz = [arg{:}];
		if ~all(siz == round(siz))
			throwAsCaller(MException('MATLAB:checkDimScalar:scalarSize', 'Size arguments must be integer scalars.'));
		end
	end
end
