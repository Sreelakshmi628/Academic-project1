%% Metric 5: Volume Statistics
function [stats1, stats2] = calculate_volume_statistics(vol1, vol2, labels1, labels2)
    stats1 = struct();
    stats2 = struct();
    
    % Total voxels
    stats1.total_voxels = numel(vol1);
    stats2.total_voxels = numel(vol2);
    
    % Number of segmented regions
    stats1.num_regions = max(labels1(:));
    stats2.num_regions = max(labels2(:));
    
    % Segmented volume
    stats1.segmented_voxels = sum(labels1(:) > 0);
    stats2.segmented_voxels = sum(labels2(:) > 0);
    
    % Overlap ratio
    mask1 = labels1 > 0;
    mask2 = labels2 > 0;
    overlap = sum(mask1(:) & mask2(:));
    union = sum(mask1(:) | mask2(:));
    stats1.overlap_ratio = overlap / union;
end

