classdef PermutedDataView < data.view.DataView
    %PERMUTEDDATAVIEW View class for permuted array dimensions
    %   The PermutedDataView class provides a view of a data source with
    %   permuted dimensions, similar to MATLAB's permute function. This allows
    %   reordering dimensions without copying the data.
    %
    %   Properties:
    %      order - Vector specifying the new order of dimensions
    %
    %   Example:
    %      % Create a 3x4x2 array
    %      a = data.buffer(rand(3,4,2));
    %      % Create a view with dimensions permuted to [2,1,3]
    %      % Result will be 4x3x2
    %      b = data.view.PermutedDataView(a, [2,1,3]);
    %
    %   See also DATA.VIEW.DATAVIEW, PERMUTE
    
	properties (GetAccess = public, SetAccess = private)
		order   % New order of dimensions
	end
	
	methods (Access = protected)
		function this = initialize (this, order)
            %INITIALIZE Initialize the permuted view
            %   Initialize a permuted view with the specified dimension order
            %
            %   Input:
            %      order - Vector specifying new dimension order
            %
            %   The order vector must contain a valid permutation of the
            %   dimensions (e.g., [2,1,3] for a 3D array)
            
			arguments
				this				data.view.DataView
				order(1,:)			double {mustBeInteger, mustBePositive}
			end
			
			ndim = length(this.dim);
			if length(order) < ndim
				error('MATLAB:permute:tooFewIndices', 'ORDER must have at least N elements for an N-D array');
			end
			if length(unique(order)) < length(order)
				error('MATLAB:permute:repeatedIndex', 'ORDER cannot contain repeated permutation indices');
			end
			if ~all(sort(order) == 1:length(order))
				error('MATLAB:permute:badIndex', 'ORDER contains an invalid permutation index');
			end
			dims = [this.dim, ones(1,length(order))];
			this.dim = dims(order);
			this.order = order(1:length(this.dim));
		end
		
		function data = getData (this, subs)
            %GETDATA Get data from the permuted view
            %   DATA = GETDATA(OBJ, SUBS) retrieves data from the source,
            %   applying the dimension permutation
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array with permuted dimensions
            
			[subs, siz] = permuteSubscripts(this, subs);
			data = getSourceData(this, subs, siz);
		end
		
		function setData (this, subs, data)
            %SETDATA Set data in the permuted view
            %   SETDATA(OBJ, SUBS, DATA) writes data to the source,
            %   accounting for the dimension permutation
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %      DATA - Data to write
            
			subs = permuteSubscripts(this, subs);
			setSourceData(this, subs, data);
		end
		
		function [subs, siz] = permuteSubscripts (this, subs)
            %PERMUTESUBSCRIPTS Transform subscripts for permuted dimensions
            %   [SUBS, SIZ] = PERMUTESUBSCRIPTS(OBJ, SUBS) transforms the
            %   input subscripts according to the dimension permutation
            %
            %   Input:
            %      SUBS - Original subscripts
            %
            %   Output:
            %      SUBS - Transformed subscripts
            %      SIZ  - Size of the resulting array
            
			[subs, siz] = checkSubscripts(this, subs, "grid");
			subs(this.order) = subs;
			subs = {sub2ind(this.dataSource.dim, subs{:})};
		end
	end
end
