classdef stream < data
    %STREAM A data stream class for reading binary data
    %   The stream class provides functionality for reading binary data from
    %   files or input streams. It supports different data types, endianness,
    %   and lazy loading of data.
    %
    %   Properties:
    %      name       - Name or identifier of the stream source
    %      offset     - Byte offset in the stream where data starts
    %      endianness - Byte order of the data (big-endian or little-endian)
    %
    %   Example:
    %      % Create a stream from a binary file
    %      s = data.stream('data.bin', datatype.Single, [100 100]);
    %
    %      % Read a portion of the data
    %      data = s(1:10, 1:10);
    %
    %   See also DATA, DATATYPE, IO.CONSTANTS.ENDIANNESS
    
	properties (GetAccess = public, SetAccess = immutable)
		name        % Name or identifier of the stream source
		offset      % Byte offset where data starts
		endianness  % Byte order of the data
	end

	properties (Access = private)
		reader		stream.reader  % Underlying stream reader
	end

	properties (Access = private, Transient)
		buffer      % Internal data buffer
	end

	methods (Access = public)
		function this = stream (file, dataType, dim, offset, readOnly, endianness)
            %STREAM Construct a new stream object
            %   S = STREAM(FILE) creates a stream from a file or input stream
            %   S = STREAM(FILE, DATATYPE) specifies the data type to read
            %   S = STREAM(FILE, DATATYPE, DIM) specifies the data dimensions
            %   S = STREAM(FILE, DATATYPE, DIM, OFFSET) specifies starting byte offset
            %   S = STREAM(FILE, DATATYPE, DIM, OFFSET, READONLY) specifies read-only mode
            %   S = STREAM(FILE, DATATYPE, DIM, OFFSET, READONLY, ENDIANNESS) specifies byte order
            %
            %   Input arguments:
            %      FILE       - Filename, file object, or input stream
            %      DATATYPE   - Type of data to read (default: uint8)
            %      DIM        - Dimensions of the data array (default: stream size)
            %      OFFSET     - Starting byte offset (default: 0)
            %      READONLY   - Read-only flag (default: false)
            %      ENDIANNESS - Byte order (default: system default)
            
			arguments
				file
				dataType(1,1)		datatype = datatype.Uint8
				dim(1,:)			double {mustBeInteger, mustBeNonnegative} = []
				offset(1,1)			double {mustBeInteger, mustBeNonnegative} = 0
				readOnly(1,1)		logical = false
				endianness(1,1)		io.constants.Endianness = io.constants.Endianness.Default
			end

			if ischar(file) || isstring(file) || iscellstr(file)
				file = string(file);
				assert(isscalar(file), "Invalid argument at position 1. Must be a scalar string or convertible to a scalar string.");
				reader = stream.reader(file);
			elseif isa(file, 'stream.input.InputStream')
				assert(isscalar(file), "Invalid argument at position 1. Must be a scalar input stream.");
				reader = stream.reader(file);
			elseif isa(file, 'stream.reader')
				assert(isscalar(file), "Invalid argument at position 1. Must be a scalar stream reader.");
				reader = file;
			else
				error("Invalid argument at position 1. Must be a file name, or a file object, or a stream.");
			end
			reader.cursor = offset;
			reader.endianness = endianness;
			if isempty(dim)
				dim = reader.streamSize - offset;
			end

			this = this@data(dim, dataType, readOnly);
			this.name = reader.name;
			this.offset = offset;
			this.endianness = reader.endianness;
			this.reader = reader;
			
			expectedLength = offset + prod(dim) * dataType.bitsPerElement/8;
			if expectedLength > this.reader.streamSize
				if this.reader.compressed
					maxVal = uint64(intmax('uint32')) + 1;
					if expectedLength > maxVal && mod(expectedLength - this.reader.streamSize, maxVal) == 0
						% This means that the uncompressed size is >= 2^32
						% bytes, and in this case stream.numBytes reports the
						% uncompressed size mod 2^32: so if this check is true,
						% the stream is probably ok
						return;
					end
				end
				sourceTooSmall(this);
			end
		end
	end

	methods (Static)
		function this = loadobj (this)
            %LOADOBJ Load object from MAT-file
            %   Called when loading a stream object from a MAT-file
            %   Restores the stream cursor position and endianness
            
			this.reader.cursor = this.offset;
			this.reader.endianness = this.endianness;
		end
	end

	methods (Access = protected)
		function data = getData (this, subs)
            %GETDATA Read data from the stream
            %   DATA = GETDATA(OBJ, SUBS) reads data from the stream at the
            %   specified subscripts, loading it into the buffer if necessary
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      DATA - Retrieved data array
            
			[subs, dim] = checkSubscripts(this, subs, "indices");
			subs = loadData(this, subs);
			data = reshape(this.buffer(subs), dim);
		end

		function setData (this, subs, data)
            %SETDATA Write data to the stream
            %   SETDATA(OBJ, SUBS, DATA) writes data to the stream at the
            %   specified subscripts, loading the required portion into the
            %   buffer first if necessary
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %      DATA - Data to write
            
			subs = checkSubscripts(this, subs, "indices");
			subs = loadData(this, subs);
			this.buffer(subs) = data(:);
			dataChanged(this);
		end
	end

	methods (Access = private)
		function subs = loadData (this, subs)
            %LOADDATA Load required data into the buffer
            %   Internal method that ensures all required data is loaded
            %   into the buffer before access. Extends the buffer if needed.
            %
            %   Input:
            %      SUBS - Cell array of subscripts
            %
            %   Output:
            %      SUBS - Processed subscripts for buffer access
            
			subs = subs{1}(:);
			last = max(subs);
			if length(this.buffer) < last
				this.buffer = [this.buffer, read(this.reader, this.dataType.type, last - length(this.buffer))];
			end
		end
	end
end