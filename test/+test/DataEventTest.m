classdef DataEventTest < matlab.unittest.TestCase
    %DATAEVENTTEST Test event handling in data objects
    %   Tests event notification and handling
    
    properties (TestParameter)
        eventTypes = {'DataChanged', 'ObjectBeingDestroyed'}
    end
    
    properties
        eventCalled
        eventData
    end
    
    methods (Test)
        function testDataChangedEvent(testCase)
            % Test DataChanged event firing
            obj = data.buffer(zeros(2));
            
            % Setup event listener
            testCase.eventCalled = false;
            addlistener(obj, 'DataChanged', @(src,evt)testCase.onDataChanged(src,evt));
            
            % Modify data and verify event
            obj(1,1) = 1;
            testCase.verifyTrue(testCase.eventCalled, 'DataChanged event not fired');
        end
        
        function testViewEventPropagation(testCase)
            % Test event propagation through views
            src = data.buffer(zeros(2));
            view = copy(src);
            
            % Setup event listeners
            testCase.eventCalled = false;
            addlistener(view, 'DataChanged', @(src,evt)testCase.onDataChanged(src,evt));
            
            % Modify source and verify view event
            src(1,1) = 1;
            testCase.verifyTrue(testCase.eventCalled, 'Event not propagated to view');
        end
        
        function testObjectDestruction(testCase)
            % Test object destruction event
            src = data.buffer(zeros(2));
            view = copy(src);
            
            % Setup event listener
            testCase.eventCalled = false;
            addlistener(src, 'ObjectBeingDestroyed', ...
                @(src,evt)testCase.onObjectDestroyed(src,evt));
            
            % Destroy source and verify event
            delete(src);
            testCase.verifyTrue(testCase.eventCalled, 'Destruction event not fired');
            
            % Verify view is also destroyed
            testCase.verifyError(@()view.value, 'MATLAB:class:InvalidHandle');
        end
    end
    
    methods
        function onDataChanged(testCase, ~, ~)
            testCase.eventCalled = true;
        end
        
        function onObjectDestroyed(testCase, ~, ~)
            testCase.eventCalled = true;
        end
	end
end
