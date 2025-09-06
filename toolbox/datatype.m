classdef datatype
    %DATATYPE Enumeration class for supported numeric data types
    %   The datatype class defines an enumeration of supported numeric data types
    %   with their properties and conversion capabilities. It provides a unified
    %   way to handle different numeric types in MATLAB.
    %
    %   Properties:
    %      type           - String representation of the data type (e.g., 'double')
    %      bitsPerElement - Number of bits used to store each element
    %      integer        - Logical flag indicating if type is integer
    %      unsigned       - Logical flag indicating if type is unsigned
    %      min           - Minimum value for the data type
    %      max           - Maximum value for the data type
    %
    %   Available types:
    %      Int8, Uint8    - 8-bit signed/unsigned integer
    %      Int16, Uint16  - 16-bit signed/unsigned integer
    %      Int32, Uint32  - 32-bit signed/unsigned integer
    %      Int64, Uint64  - 64-bit signed/unsigned integer
    %      Single         - 32-bit floating point (alias: Float32)
    %      Double         - 64-bit floating point (alias: Float64)
    %
    %   Example:
    %      dt = datatype.Double;
    %      disp(dt.bitsPerElement)  % Displays: 64
    %      disp(dt.integer)         % Displays: false
    %
    %   See also DATA, INTMIN, INTMAX, REALMIN, REALMAX
    
	properties (GetAccess = public, SetAccess = immutable)
		type            % String representation of the data type
		bitsPerElement  % Number of bits per element
		integer         % Flag indicating if type is integer
		unsigned        % Flag indicating if type is unsigned
		min = -Inf     % Minimum value for the data type
		max =  Inf     % Maximum value for the data type
	end
	
	properties (GetAccess = private, SetAccess = immutable)
		conversionFcn
	end
	
	enumeration
		Int8       ( 'int8'  ,  8 ,  true)
		Uint8      ('uint8'  ,  8 ,  true)
		Int16      ( 'int16' , 16 ,  true)
		Uint16     ('uint16' , 16 ,  true)
		Int32      ( 'int32' , 32 ,  true)
		Uint32     ('uint32' , 32 ,  true)
		Int64      ( 'int64' , 64 ,  true)
		Uint64     ('uint64' , 64 ,  true)
		Single     ('single' , 32 , false)
		Double     ('double' , 64 , false)
		Float32    ('single' , 32 , false)
		Float64    ('double' , 64 , false)
	end
		
	methods
		function this = datatype (type, bitsPerElement, integer)
            %DATATYPE Constructor for datatype class
            %   DT = DATATYPE(TYPE, BITSPERELEMENT, ISINTEGER) creates a new
            %   datatype object with specified properties
            %
            %   Input:
            %      TYPE - String name of the data type (e.g., 'double')
            %      BITSPERELEMENT - Number of bits used per element
            %      ISINTEGER - Logical flag indicating if type is integer
            %
            %   This constructor is used internally by the enumeration and
            %   should not be called directly.
            
			this.type			= type;
			this.conversionFcn	= str2func(type);
			this.bitsPerElement = bitsPerElement;
			this.integer		= integer;
			if integer
				this.min		= intmin(type);
				this.max		= intmax(type);
			else
				this.min		= realmin(type);
				this.max		= realmax(type);
			end
			this.unsigned		= this.min == 0;
		end
		
		function flag = isinteger (this)
            %ISINTEGER Check if datatype is integer
            %   FLAG = ISINTEGER(DT) returns true if datatype DT represents
            %   an integer type, false otherwise
            %
            %   For arrays of datatypes, returns an array of logical values.
            
			flag = reshape([this.integer], size(this));
		end
		
		function y = apply (this, x)
            %APPLY Convert data to this datatype
            %   Y = APPLY(DT, X) converts input X to the datatype DT
            %
            %   Input:
            %      X - Input data to convert
            %
            %   Output:
            %      Y - Data converted to type DT.type
            
			y = this.conversionFcn(x);
		end

		function f = eq (this, that)
            %EQ Equal comparison for datatypes
            %   F = EQ(DT1, DT2) returns true if DT1 and DT2 represent
            %   the same data type
            
			f = strcmp({this.type}, {that.type});
		end

		function f = ne (this, that)
            %NE Not equal comparison for datatypes
            %   F = NE(DT1, DT2) returns true if DT1 and DT2 represent
            %   different data types
            
			f = ~strcmp({this.type}, {that.type});
		end
	end
end