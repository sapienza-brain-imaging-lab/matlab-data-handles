classdef MultipleDataView < data.view.DataView
    %MULTIPLEDATAVIEW View class for concatenated data sources
    %   The MultipleDataView class provides a unified view of multiple data
    %   sources concatenated along a specified dimension. This is useful for
    %   combining multiple arrays or data sources into a single array view.
    %
    %   Properties:
    %      dimension    - Dimension along which sources are concatenated
    %      sourceDim    - Dimensions of each source array
    %      sourceOffset - Starting indices for each source in the concatenated array
    %
    %   Example:
    %      a = data.buffer(rand(3,4));
    %      b = data.buffer(rand(3,4));
    %      % Concatenate along dimension 2 (horizontally)
    %      c = data.view.MultipleDataView(2, a, b);
    %      % Result is a 3x8 array view
    %
    %   See also DATA.VIEW.DATAVIEW, CAT
    
	properties (GetAccess = private, SetAccess = private)
		dimension    % Dimension along which sources are concatenated
		sourceDim   % Dimensions of source arrays
		sourceOffset % Starting indices for each source
	end
	
	methods (Access = public)
		function this = MultipleDataView (dr, source)
            %MULTIPLEDATAVIEW Construct a view of concatenated data sources
            %   V = MULTIPLEDATAVIEW(DIM, A, B, ...) creates a view that concatenates
            %   the data sources A, B, ... along the dimension DIM
            %
            %   Input arguments:
            %      DIM    - Dimension along which to concatenate (positive integer)
            %      A,B,... - Data sources to concatenate
            %
            %   The dimensions of all sources must match except along the
            %   concatenation dimension.
            
			arguments
				dr(1,1)		double {mustBeInteger, mustBePositive}
			end
			
			arguments (Repeating)
				source		data
			end
			
			narginchk(2,Inf);
			this = this@data.view.DataView(source{1}, dr, source{:});
		end
	end
	
	methods (Access = protected)
		function this = initialize (this, dr, source)
			arguments
				this		data.view.DataView
				dr(1,1)		double {mustBeInteger, mustBePositive}
			end
			
			arguments (Repeating)
				source		data
			end
			
			dims		= cellfun(@(x)x.dim, source, 'UniformOutput', false);
			ndim		= cellfun(@length, dims);
			odim		= ones(length(dims), max([ndim, dr]));
			for i=1:length(dims)
				odim(i, 1:ndim(i)) = dims{i};
			end
			if any(diff(odim(:,[1:(dr-1) (dr+1):end]),1,1))
				error('MATLAB:catenate:dimensionMismatch', 'CAT arguments dimensions are not consistent.');
			end
			em			= find(~prod(odim,2));
			source(em)	= [];
			odim(em,:)	= [];
			
			c			= [0; cumsum(odim(:,dr))];
			pos			= ones(size(odim));
			pos(:,dr)	= c(1:end-1) + 1;
			
			this.dataSource		= source;
			this.dim			= [odim(1,1:(dr-1)), sum(odim(:,dr)), odim(1,(dr+1):end)];
			this.dataType		= selectDatatype(cellfun(@(x)x.dataType, source));
			this.readOnly		= this.readOnly || any(cellfun(@(x)x.readOnly, source));
			this.dimension		= dr;
			this.sourceDim		= odim;
			this.sourceOffset	= pos;
		end
		
		function checkSize (~)
		end
		
		function flushDataSource (this)
			this.dataSource = cellfun(@flush, this.dataSource, 'UniformOutput', false);
		end
		
		function data = getData (this, subs)
            %GETDATA Get data from concatenated sources
            %   DATA = GETDATA(OBJ, SUBS) retrieves data from the concatenated
            %   view, mapping the subscripts to the appropriate source arrays
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array
            %
            %   The method handles both linear and subscript indexing, mapping
            %   the requested indices to the appropriate source arrays.
            
			[subs, siz] = checkSubscripts(this, subs);
			if length(subs) > 1 || ndims(this) == 1
				data			= zeros(cellfun(@length, subs), this.dataType.type);
				globalSubs		= cell(size(subs));
				componentSubs	= cell(size(subs));
				for i=1:length(this.dataSource)
					for j=1:length(subs)
						globalSubs{j}    = find(subs{j} >= this.sourceOffset(i,j) & subs{j} < (this.sourceOffset(i,j) + this.sourceDim(i,j)));
						componentSubs{j} = double(subs{j}(globalSubs{j})) - this.sourceOffset(i,j) + 1;
					end
					if ~any(cellfun(@isempty, globalSubs))
						data(globalSubs{:}) = getData(this.dataSource{i}, componentSubs(:));
					end
				end
			else
				data							= zeros(size(subs{1}), this.dataType.type);
				[subs{1:length(size(this))}]	= ind2sub(size(this), double(subs{1}(:)'));
				msk								= true(size(subs{1}));
				componentSubs					= cell(size(subs));
				for i=1:length(this.dataSource)
					msk(:) = true;
					for j=1:length(subs)
						componentSubs{j} = double(subs{j}) - this.sourceOffset(i,j) + 1;
						msk = msk & componentSubs{j} > 0 & componentSubs{j} <= this.sourceDim(i,j);
					end
					if any(msk)
						for j=1:length(subs)
							componentSubs{j} = componentSubs{j}(msk);
						end
						ind = sub2ind(this.sourceDim(i,:), componentSubs{:});
						data(msk) = getData(this.dataSource{i}, {ind});
					end
				end
			end
			data = reshape(data, siz);
		end
		
		function setData (this, subs, data)
			subs = checkSubscripts(this, subs);
			if length(subs) > 1 || ndims(this) == 1
				globalsubs    = cell(size(subs));
				componentsubs = cell(size(subs));
				for i=1:length(this.dataSource)
					for j=1:length(subs)
						globalsubs{j}    = find(subs{j} >= this.sourceOffset(i,j) & subs{j} < (this.sourceOffset(i,j) + this.sourceDim(i,j)));
						componentsubs{j} = double(subs{j}(globalsubs{j})) - this.sourceOffset(i,j) + 1;
					end
					if numel(data) == 1
						setData(this.dataSource{i}, componentsubs, data);
					else
						setData(this.dataSource{i}, componentsubs, data(globalsubs{:}));
					end
				end
			else
				[subs{1:length(size(this))}] = ind2sub(size(this), double(subs{1}(:)'));
				msk           = true(size(subs{1}));
				componentsubs = cell(size(subs));
				for i=1:length(this.dataSource)
					msk(:) = true;
					for j=1:length(subs)
						msk = msk & subs{j} >= this.sourceOffset(i,j) & subs{j} < (this.sourceOffset(i,j) + this.sourceDim(i,j));
					end
					if any(msk)
						for j=1:length(subs)
							componentsubs{j} = double(subs{j}(msk)) - this.sourceOffset(i,j) + 1;
						end
						ind = sub2ind(this.sourceDim(i,:), componentsubs{:});
						if numel(data) == 1
							setData(this.dataSource{i}, {ind}, data);
						else
							setData(this.dataSource{i}, {ind}, data(msk));
						end
					end
				end
			end
		end
	end
end

function dt = selectDatatype (dt)
	order = [datatype.Double
		datatype.Single
		datatype.Uint64
		datatype.Int64
		datatype.Uint32
		datatype.Int32
		datatype.Uint16
		datatype.Int16
		datatype.Uint8
		datatype.Int8];
	dt = order(find(ismember(order, dt), 1));
end