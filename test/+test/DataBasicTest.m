classdef DataBasicTest < matlab.unittest.TestCase
    %DATABASICTEST Test basic functionality of data objects
    %   Tests core functionality like creation, indexing, and basic operations
    
    properties (TestParameter)
        dims = {[1 1], [10 1], [1 10], [10 10], [2 3 4]}
        types = {datatype.Double, datatype.Single, ...
                datatype.Int8, datatype.Uint8, ...
                datatype.Int16, datatype.Uint16, ...
                datatype.Int32, datatype.Uint32, ...
                datatype.Int64, datatype.Uint64}
    end
    
    methods (Test)
        function testCreation(testCase, dims, types)
            % Test object creation with different dimensions and types
            obj = data.buffer(dims, types);
            
            testCase.verifyEqual(obj.dim, dims, 'Dimensions mismatch');
            testCase.verifyEqual(obj.dataType, types, 'Data type mismatch');
        end
        
        function testIndexing(testCase)
            % Test various indexing methods
            src = magic(4);
            obj = data.buffer(src);
            
            % Simple indexing
            testCase.verifyEqual(obj(2,3), src(2,3));
            
            % Range indexing
            testCase.verifyEqual(obj(1:2, :), src(1:2, :));
            
            % Logical indexing
            mask = src > 10;
            testCase.verifyEqual(obj(mask), src(mask));
            
            % Linear indexing
            testCase.verifyEqual(obj(5), src(5));
        end
        
        function testBraceIndexing(testCase)
            % Test curly brace indexing for views
            src = magic(4);
            obj = data.buffer(src);
            
            % Create view with braces
            view = obj{1:2, :};
            
            % Verify view dimensions
            testCase.verifyEqual(view.dim, [2 4]);
            
            % Modify source and verify view updates
            obj(1,1) = 99;
            testCase.verifyEqual(view(1,1), 99);
        end
        
        function testAssignment(testCase)
            % Test value assignment
            obj = data.buffer(zeros(3));
            
            % Single element
            obj(1,1) = 5;
            testCase.verifyEqual(obj(1,1), 5);
            
            % Range assignment
            obj(2:3, :) = ones(2,3);
            testCase.verifyEqual(obj(2:3, :), ones(2,3));
            
            % Logical assignment
            obj(value(obj) > 0) = 2;
            testCase.verifyEqual(obj(1,1), 2);
        end
        
        function testReadOnly(testCase)
            % Test read-only protection
            obj = data.buffer([1,1], datatype.Double, true);
            
            % Verify read-only flag
            testCase.verifyTrue(obj.readOnly);
            
            % Verify write protection
            testCase.verifyError(@() try2assign(obj), 'data:cantwrite');
        end
    end
end

function try2assign (obj)
	obj(1,1) = 2;
end
