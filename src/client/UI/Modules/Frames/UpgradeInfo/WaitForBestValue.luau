return function(getter: () -> any, target: any)
	return getter() == target
end