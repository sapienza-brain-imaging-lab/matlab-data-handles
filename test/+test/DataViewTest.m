classdef DataViewTest < matlab.unittest.TestCase
    %DATAVIEWTEST Test data view functionality
    %   Tests various view types and their behaviors
    
    properties (TestParameter)
        viewTypes = {'basic', 'slice', 'scaled', 'threshold', 'permuted'}
    end
    
    methods (Test)
        function testBasicView(testCase)
            % Test basic view creation and update propagation
            src = data.buffer(magic(4));
            view = copy(src);
            
            % Verify initial state
            testCase.verifyEqual(view.value, src.value);
            
            % Modify source and verify view updates
            src(1,1) = 99;
            testCase.verifyEqual(view(1,1), 99);
        end
        
        function testSliceView(testCase)
            % Test slice view functionality
			val = magic(4);
            src = data.buffer(val);
            view = src{1:2, :};
            
            % Verify dimensions
            testCase.verifyEqual(view.dim, [2 4]);
            
            % Verify content
            testCase.verifyEqual(view.value, val(1:2,:));
            
            % Test update propagation
            src(1,1) = 99;
            testCase.verifyEqual(view(1,1), 99);
        end
        
        function testScaledView(testCase)
            % Test scaled view functionality
            src = data.buffer(ones(3));
            slope = 2;
            intercept = 1;
            view = scale(src, slope, intercept);
            
            % Verify scaling
            testCase.verifyEqual(view.value, ones(3)*slope + intercept);
            
            % Test update propagation
            src(1,1) = 2;
            testCase.verifyEqual(view(1,1), 2*slope + intercept);
        end
        
        function testThresholdView(testCase)
            % Test threshold view functionality
            src = data.buffer(magic(3));
            threshold = 5;
            view = src.threshold(threshold);
            
            % Verify thresholding
            expected = magic(3);
            expected(expected < threshold) = NaN;
            testCase.verifyEqual(view.value, expected);
        end
        
        function testPermutedView(testCase)
            % Test permuted view functionality
            src = data.buffer(reshape(1:24, [2 3 4]));
            view = permute(src, [2 1 3]);
            
            % Verify permutation
            testCase.verifyEqual(view.dim, [3 2 4]);
            testCase.verifyEqual(view.value, permute(reshape(1:24, [2 3 4]), [2 1 3]));
        end
        
        function testNestedViews(testCase)
            % Test nested view behavior
			val = magic(4);
            src = data.buffer(val);
            view1 = src{1:2, :};
            view2 = scale(view1, 2);
            
            % Verify nested transformation
            testCase.verifyEqual(view2.value, val(1:2,:) * 2);
            
            % Test update propagation through chain
            src(1,1) = 99;
            testCase.verifyEqual(view2(1,1), 99 * 2);
        end
	end
end
