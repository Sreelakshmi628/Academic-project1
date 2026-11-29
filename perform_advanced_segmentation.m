%% Advanced Segmentation Function
function [segmented_vol, label_vol] = perform_advanced_segmentation(volume, modality)
    % Advanced multi-level segmentation using adaptive thresholding
    % and morphological operations
    
    [rows, cols, slices] = size(volume);
    label_vol = zeros(size(volume));
    segmented_vol = zeros(size(volume));
    
    % Enhance contrast
    vol_enhanced = adapthisteq(mat2gray(volume(:,:,round(slices/2))));
    mean_intensity = mean(volume(:));
    std_intensity = std(volume(:));
    
    % Multi-level thresholding with k-means clustering
    vol_vec = volume(:);
    vol_vec = vol_vec(vol_vec > mean_intensity - 2*std_intensity);
    
    % Use k-means for 3-4 tissue classes
    num_classes = 3;
    if strcmp(modality, 'CT')
        num_classes = 4;  % Bone, soft tissue, fat, air
    end
    
    try
        [idx, centers] = kmeans(double(vol_vec), num_classes, 'MaxIter', 100, 'Replicates', 3);
        [centers_sorted, sort_idx] = sort(centers);
        
        % Create threshold levels
        thresholds = zeros(1, num_classes);
        for i = 1:num_classes
            thresholds(i) = centers_sorted(i);
        end
        
        % Apply segmentation slice by slice
        for z = 1:slices
            slice = volume(:,:,z);
            slice_labels = zeros(size(slice));
            
            % Adaptive thresholding for each region
            for level = 1:num_classes
                if level == 1
                    mask = slice >= thresholds(1);
                elseif level == num_classes
                    mask = slice >= thresholds(level);
                else
                    mask = (slice >= thresholds(level)) & (slice < thresholds(level+1));
                end
                
                % Morphological operations to clean up
                se = strel('disk', 2);
                mask = imopen(mask, se);
                mask = imclose(mask, se);
                mask = bwareaopen(mask, 50);  % Remove small regions
                
                slice_labels(mask) = level;
            end
            
            label_vol(:,:,z) = slice_labels;
            segmented_vol(:,:,z) = slice .* (slice_labels > 0);
        end
        
        % Post-processing: 3D connected component analysis
        for level = 1:num_classes
            tissue_mask = (label_vol == level);
            if sum(tissue_mask(:)) > 0
                CC = bwconncomp(tissue_mask, 26);
                if CC.NumObjects > 0
                    numPixels = cellfun(@numel, CC.PixelIdxList);
                    [~, largest_idx] = maxk(numPixels, min(3, CC.NumObjects));
                    
                    % Keep only largest connected components
                    clean_mask = false(size(tissue_mask));
                    for i = 1:length(largest_idx)
                        clean_mask(CC.PixelIdxList{largest_idx(i)}) = true;
                    end
                    label_vol(tissue_mask & ~clean_mask) = 0;
                end
            end
        end
        
    catch
        % Fallback to simple Otsu thresholding
        thresh = graythresh(volume);
        for z = 1:slices
            slice = volume(:,:,z);
            mask = imbinarize(slice, thresh);
            label_vol(:,:,z) = mask;
            segmented_vol(:,:,z) = slice .* mask;
        end
    end
    
    segmented_vol = mat2gray(segmented_vol);
end

