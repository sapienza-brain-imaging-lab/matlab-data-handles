# Data Handle Toolbox

A MATLAB toolkit that enables pass-by-reference semantics for numeric arrays, allowing you to work with matrix handles as if they were regular MATLAB matrices. Unlike standard MATLAB arrays which are passed by value (copied when assigned or passed to functions), data objects created with this toolbox are passed by reference, maintaining a single instance of the underlying data.

This means you can:
- Create references to existing matrices without copying data
- Pass large arrays to functions without memory overhead
- Create views into subsets of data (slices, permutations) that automatically update when the source changes
- Apply transformations (scaling, thresholding) that compute on-demand without storing transformed data
- Be notified through events when matrix data change

The toolbox seamlessly integrates with MATLAB's native array syntax:
```matlab
A = data.buffer(rand(1000));   % Create a handle to a large matrix
B = A(1:2:end, :);             % Reads some data into a regular MATLAB matrix
                               % (B contains a COPY of data in A)
C = A{1:2:end, :};             % Create a view of the same portion of the matrix
                               % (C contains a REFERENCE to data in A)
D = scale(A, 2);               % Create a view that multiplies values by 2
A(1,1) = 1;                    % Modifies original data, C and D update automatically

disp(C(1))                     % will be 1, i.e., a reference to A(1,1)
disp(D(1))                     % will be 2, i.e., a reference to A(1,1) after scaling
disp(B(1))                     % will be the original random value, since B is a copy
```

## Key Concepts

### Data Sources

The toolkit provides several built-in data sources, each serving different use cases:

- **Buffer** (`data.buffer`): Direct in-memory storage
```matlab
  % Create from existing data
  A = data.buffer(rand(1000));
  
  % Create empty buffer with specific type
  B = data.buffer([100 100], datatype.Single);
```

- **Cache** (`data.cache`): Lazy-loading for large datasets
```matlab
  % Create cache that loads data on demand
  A = data.cache(@() load('large_matrix.mat', 'data'), [10000 10000]);
  
  % Data are loaded on demand when first accessed
  subset = A(1:100, 1:100);
```

- **Stream** (`data.stream`): Streaming access to data
```matlab
  % Create stream from file
  A = data.stream('huge_matrix.bin', [1000 1000], datatype.Double);
  
  % Read specific portions without loading entire file
  chunk = A(:, 1:100);
```
Streams require the [Streaming I/O Toolbox](https://github.com/sapienza-brain-imaging-lab/matlab-streams).

### Data Views

Views provide different ways to look at or transform data without copying:

- **Basic View**: Simple reference
```matlab
  original = data.buffer(rand(100));
  reference = copy(original);       % Creates a view of the same data
  independent = deepcopy(original); % Creates a separate copy
```

- **Slice View** (`data.view.DataSliceView`): Access to data subsets
```matlab
  A = data.buffer(rand(100));
  B = A{1:2:end, :};     % View of odd rows
  C = A{:, 10:20};       % View of specific columns
```

- **Permuted View** (`data.view.PermutedDataView`): Dimension reordering
```matlab
  A = data.buffer(rand(10, 20, 5));
  B = permute(A, [2 1 3]); % Transpose first two dimensions
```
In this example, `B` will be a reference to the data in `A` after permutation,
i.e., modifying `A(3,2,4)` will modify `B(2,3,4)`.

- **Multiple View** (`data.view.MultipleDataView`): Data concatenation
```matlab
  A = data.buffer(rand(10, 5));
  B = data.buffer(rand(10, 5));
  C = cat(2, A, B);      % Horizontal concatenation view
```
In this example, `C` will behave as a standard concatenation of the two
matrices `A` and `B`, but will point to the same data.

- **Scaled View** (`data.view.ScaledDataView`): Linear transformation
```matlab
  A = data.buffer(rand(100));
  B = scale(A, 2, 1);    % View where values are 2*A + 1
```

- **Thresholded View** (`data.view.ThresholdedDataView`): Value filtering
```matlab
  A = data.buffer(rand(100));
  B = threshold(A, 0.5); % View where values < 0.5 become NaN
```

## Performance and Optimization

The toolkit is designed to handle large amounts of data efficiently through:
- Minimization of memory copies
- Lazy loading of data when possible
- View-based operations without memory allocation
- Caching of intermediate results

## Extensibility

The system is easily extensible through:
1. Implementation of new specialized views
2. Implementation of new specialized data sources

### Custom Data Source Example

Minimal example of a specialized data source:

```matlab
classdef MyDataSource < data
    methods (Access = protected)
        function data = getData(this, subs)
            % Implement data access logic
        end
        
        function setData(this, subs, data)
            % Implement data writing logic
        end
    end
end
```

### Custom View Example

Example of a view that applies a moving average along the first dimension:

```matlab
classdef MovingAverageView < data.view.DataView
    properties (SetAccess = private)
        windowSize
    end
    
    methods
    end
    
    methods (Access = protected)
        function this = initialize(this, windowSize)
            this.windowSize = windowSize;
            % Adjust dimensions: output is smaller by (windowSize-1)
            this.dim(1) = this.dim(1) - windowSize + 1;
			this.readOnly = true;
        end

        function data = getData(this, subs)
            % Expand subscripts to include window
            expandedSubs = subs;
            expandedSubs{1} = subs{1}(:)' + (0:this.windowSize-1);
            % Get data from source
            raw = getSourceData(this, expandedSubs);
            % Apply moving average
            data = mean(raw, 1);
        end
    end
end
```

Usage example:
```matlab
% Create a source matrix
source = data.buffer(rand(100, 10));
% Create moving average view with window size 5
mavg = MovingAverageView(source, 5);
% Access averaged data - computed on demand
result = mavg(1:10, :);  % Gets average of rows 1:5, 2:6, ..., 10:14
```

## Requirements
- MATLAB R2023b or later
- Creating a data handle from a file or stream requires the Streams require the [Streaming I/O Toolbox](https://github.com/sapienza-brain-imaging-lab/matlab-streams).


## Documentation

Complete documentation is available through the `help` command.
See also the [GettingStarted.mlx](toolbox/GettingStarted.mlx) live script.

## License

This project is licensed under the BSD 3-Clause License - see the [LICENSE](toolbox/LICENSE) file for details.