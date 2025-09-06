% Data Handle Toolbox
% Version 0.1.0 22-Jul-2025
%
% The Data Handle Toolbox enables pass-by-reference semantics for numeric arrays 
% in MATLAB. It allows you to work with matrix references as if they were regular 
% MATLAB matrices, avoiding unnecessary data copies and enabling automatic updates 
% when source data changes.
%
% Core Features:
%   - Pass-by-reference semantics for numeric arrays
%   - Memory-efficient data manipulation through views
%   - Automatic propagation of changes to all references
%   - MATLAB-style array indexing and operations
%
% Data Sources (pass-by-reference array containers)
%   data           - Abstract base class for numeric arrays
%   data.buffer    - Standard in-memory storage
%   data.cache     - Lazy-loaded storage for large datasets
%   data.stream    - Streaming data access for files
%
% Data Views (reference transformations)
%   data.view.DataView          - Base reference view
%   data.view.DataSliceView     - Array subsetting/slicing
%   data.view.MultipleDataView  - Array concatenation
%   data.view.PermutedDataView  - Dimension reordering
%   data.view.ScaledDataView    - Linear scaling (ax + b)
%   data.view.ThresholdedDataView - Value thresholding
%
% Support Classes
%   datatype                    - Data type specification
%
% Getting Started
%   <a href="matlab:edit(fullfile(fileparts(which('data')), 'doc', 'GettingStarted.mlx'))">Getting Started Guide</a>
%   <a href="matlab:edit(fullfile(fileparts(which('data')), '..', 'README.md'))">README</a>
%
% Examples:
%   % Create a reference to data
%   A = data.buffer(rand(1000));
%   B = copy(A);               % B references same data as A
%   
%   % Create transformed views
%   C = A{1:2:end, :};        % View of odd rows
%   D = scale(A, 2);          % View where values are multiplied by 2
%   
%   % Changes propagate automatically
%   A(1,1) = 0;               % B, C, and D update automatically
%
% See also:
%   help data             - Base class documentation
%   help data.buffer      - In-memory storage
%   help data.view        - View system documentation
