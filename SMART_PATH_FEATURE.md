# Smart Path Highlighting Feature

## Overview
This feature adds poe.ninja-style hover-to-highlight and click-to-allocate functionality to the passive skill tree. When you hover over an unallocated node within 8 nodes distance, it shows the shortest path highlighted in green, and clicking the node allocates all nodes in that path automatically.

## Implementation Details

### Modified File
- **src/Classes/PassiveTreeView.lua**

### Key Changes

#### 1. Settings (Lines ~43-46)
```lua
self.enableSmartPath = true
self.smartPathMaxDistance = 8
self.smartPathCache = {}
```
- `enableSmartPath`: Toggle feature on/off
- `smartPathMaxDistance`: Maximum nodes to search (default: 8)
- `smartPathCache`: Performance cache for calculated paths

#### 2. Hover Detection (Lines ~210-218)
When hovering over an unallocated node:
- Calculates shortest path from allocated nodes
- Stores path in `hoverNode.smartPath`
- Only calculates if not in trace mode

#### 3. Path Visualization (Lines ~260-267)
Updates hover path rendering to:
- Use smart path if available
- Fall back to standard path if smart path not available
- Highlight all nodes in the shortest path

#### 4. Click-to-Allocate (Lines ~360-370)
Left-clicking an unallocated node:
- Uses smart path if available
- Allocates all nodes in the path automatically
- Clears cache after allocation

#### 5. Cache Management
Cache is cleared when:
- Any node is allocated (line ~369)
- Any node is deallocated (line ~349)

### Algorithm: CalculateSmartPath()

#### Purpose
Finds the shortest path from any allocated node to the target node using Breadth-First Search (BFS).

#### Process
1. **Initialization**: Starts BFS from all currently allocated nodes
2. **Distance Limit**: Only explores up to `smartPathMaxDistance` nodes away
3. **Path Finding**: Uses BFS to find shortest path to target
4. **Result**: Returns array of nodes in order, or nil if unreachable/too far
5. **Caching**: Stores result for performance

#### Edge Cases Handled
- Target already allocated → returns nil
- Target unreachable → returns nil
- Target beyond distance limit → returns nil
- Multiple allocated starting points → finds globally shortest path

## User Experience

### Hovering Behavior
1. Hover over any unallocated node
2. If within 8 nodes distance:
   - Shortest path highlights in green
   - Shows exact route from allocated nodes
3. If beyond 8 nodes or unreachable:
   - Standard behavior (shows node's own path)

### Clicking Behavior
1. Click any node with smart path highlighted
2. All nodes in the path allocate automatically
3. Points are deducted for each node
4. Cache clears to recalculate new paths

## Configuration

### Enable/Disable Feature
Edit line 43 in `PassiveTreeView.lua`:
```lua
self.enableSmartPath = false  -- Disable feature
```

### Adjust Distance Limit
Edit line 44 in `PassiveTreeView.lua`:
```lua
self.smartPathMaxDistance = 12  -- Allow 12 nodes instead of 8
```

## Performance

### Caching Strategy
- Paths are cached by target node ID
- Cache invalidates on any tree change
- Prevents redundant calculations for repeated hovers

### BFS Optimization
- Early termination when target found
- Distance limit prevents excessive exploration
- Only explores from allocated nodes

## Comparison with Auto-Allocation Feature

| Feature | Auto-Allocation | Smart Path |
|---------|----------------|------------|
| **Trigger** | AI Build generation | Manual hover/click |
| **Target** | Keystones/notables only | Any node |
| **Preview** | No visual preview | Green highlighted path |
| **Distance** | Unlimited | 8 nodes (configurable) |
| **Purpose** | Bulk allocation for AI builds | Interactive exploration |

## Testing

### Test Cases
1. ✅ Hover over nearby unallocated node (< 8 nodes)
2. ✅ Hover over distant unallocated node (> 8 nodes)
3. ✅ Click node with smart path highlighted
4. ✅ Verify all path nodes allocate
5. ✅ Verify cache clears after allocation
6. ✅ Test with multiple allocated starting nodes
7. ✅ Test with disconnected tree sections

### Expected Behavior
- Smart path shows for nodes within 8 distance
- Standard path shows for nodes beyond 8 distance
- Click allocates entire smart path
- Points deduct correctly for all nodes
- Cache updates prevent stale paths

## Future Enhancements

### Potential Improvements
1. UI toggle button for enable/disable
2. Distance slider in options menu
3. Different highlight colors for different path lengths
4. Show point cost preview on hover
5. Alternative path visualization (Ctrl+hover for 2nd shortest)
6. Smart path for search results
7. Integration with build recommendations

## Troubleshooting

### Smart Path Not Showing
- Check if node is beyond 8 node distance
- Verify feature is enabled (`self.enableSmartPath = true`)
- Ensure you're not in trace mode
- Check that starting nodes are allocated

### Click Not Allocating Path
- Verify you have enough passive points
- Check if path nodes are unlockable
- Ensure node prerequisites are met

### Performance Issues
- Reduce `smartPathMaxDistance` to lower value
- Check cache is clearing properly
- Verify BFS isn't exploring too deeply

## Technical Notes

### Lua Patterns Used
- BFS queue implementation with table indexing
- Table-based visited/parent/distance tracking
- Ipairs for ordered traversal
- Goto for continue pattern

### Integration Points
- Hooks into existing hover detection system
- Reuses allocation logic from tracePath
- Leverages existing path rendering
- Compatible with undo/redo system

## Credits
Inspired by poe.ninja passive tree visualization with hover-to-highlight shortest path feature.
