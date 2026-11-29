
clear all;
close all;
clc;

%% 1. Load CT and MRI Image Data
disp('=== Medical Image Registration with Segmentation - Real-Time 3D ===');
disp('Step 1: Loading Image Data...');

% Load CT images
disp('Please select CT images folder or files...');
[ct_files, ct_path] = uigetfile({'*.png;*.jpg;*.jpeg;*.dcm;*.bmp', 'Image Files'}, ...
    'Select CT Images', 'MultiSelect', 'on');

if isequal(ct_files, 0)
    error('User cancelled CT image selection');
end

% Load MRI images
disp('Please select MRI images folder or files...');
[mri_files, mri_path] = uigetfile({'*.png;*.jpg;*.jpeg;*.dcm;*.bmp', 'Image Files'}, ...
    'Select MRI Images', 'MultiSelect', 'on');

if isequal(mri_files, 0)
    error('User cancelled MRI image selection');
end

% Convert to cell array if single file
if ~iscell(ct_files), ct_files = {ct_files}; end
if ~iscell(mri_files), mri_files = {mri_files}; end

% Read CT images
ct_volume = [];
for i = 1:length(ct_files)
    img = imread(fullfile(ct_path, ct_files{i}));
    if size(img, 3) == 3, img = rgb2gray(img); end
    img = double(img);
    if i == 1, ct_volume = zeros(size(img,1), size(img,2), length(ct_files)); end
    ct_volume(:,:,i) = img;
end

% Read MRI images
mri_volume = [];
for i = 1:length(mri_files)
    img = imread(fullfile(mri_path, mri_files{i}));
    if size(img, 3) == 3, img = rgb2gray(img); end
    img = double(img);
    if i == 1, mri_volume = zeros(size(img,1), size(img,2), length(mri_files)); end
    mri_volume(:,:,i) = img;
end

disp(['CT Volume: ', num2str(size(ct_volume))]);
disp(['MRI Volume: ', num2str(size(mri_volume))]);

is_2d = (size(ct_volume, 3) == 1);

%% 2. Preprocessing
disp('Step 2: Preprocessing...');

ct_filtered = zeros(size(ct_volume));
mri_filtered = zeros(size(mri_volume));

for i = 1:size(ct_volume, 3)
    ct_filtered(:,:,i) = medfilt2(ct_volume(:,:,i), [3 3]);
end
for i = 1:size(mri_volume, 3)
    mri_filtered(:,:,i) = medfilt2(mri_volume(:,:,i), [3 3]);
end

%% 3. Registration
disp('Step 3: Registration...');

ct_ref = ct_filtered(:,:,1);
mri_ref = mri_filtered(:,:,1);

% Resize MRI to match CT
if ~isequal(size(ct_ref), size(mri_ref))
    [h, w, d] = size(mri_filtered);
    mri_resized = zeros(size(ct_ref,1), size(ct_ref,2), d);
    for i = 1:d
        mri_resized(:,:,i) = imresize(mri_filtered(:,:,i), [size(ct_ref,1), size(ct_ref,2)]);
    end
    mri_filtered = mri_resized;
    mri_ref = mri_filtered(:,:,1);
end

% Register
[optimizer, metric] = imregconfig('monomodal');
optimizer.MaximumIterations = 300;
tform = imregtform(mat2gray(mri_ref), mat2gray(ct_ref), 'rigid', optimizer, metric);

% Apply registration
mri_registered = zeros(size(ct_filtered));
for i = 1:size(mri_filtered, 3)
    mri_registered(:,:,i) = imwarp(mri_filtered(:,:,i), tform, ...
                                   'OutputView', imref2d(size(ct_ref)));
end

%% 4. Create 3D Volume
disp('Step 4: Creating 3D Volume...');

ct_norm = mat2gray(ct_filtered);
mri_norm = mat2gray(mri_registered);

if is_2d
    disp('  Generating 3D from 2D...');
    num_slices = 30;
    ct_3d = repmat(ct_norm, [1, 1, num_slices]);
    mri_3d = repmat(mri_norm, [1, 1, num_slices]);
    
    % Add depth gradient
    for k = 1:num_slices
        factor = 0.6 + 0.4 * (1 - abs(k - num_slices/2)/(num_slices/2));
        ct_3d(:,:,k) = ct_3d(:,:,k) * factor;
        mri_3d(:,:,k) = mri_3d(:,:,k) * factor;
    end
else
    ct_3d = ct_norm;
    mri_3d = mri_norm;
end

%% 5. ADVANCED SEGMENTATION (NEW METHOD)
disp('Step 5: Performing Advanced Tissue Segmentation...');

% Segment CT volume
[ct_segmented, ct_labels] = perform_advanced_segmentation(ct_3d, 'CT');
disp(['  CT: Found ', num2str(max(ct_labels(:))), ' tissue regions']);

% Segment MRI volume
[mri_segmented, mri_labels] = perform_advanced_segmentation(mri_3d, 'MRI');
disp(['  MRI: Found ', num2str(max(mri_labels(:))), ' tissue regions']);

%% 6. Calculate and Display Metrics
disp(' ');
disp('========================================');
disp('        QUANTITATIVE METRICS');
disp('========================================');

% Metric 1: Mutual Information (Registration Quality)
mi_value = calculate_mutual_information(ct_norm(:,:,1), mri_norm(:,:,1));
disp(['1. Mutual Information: ', sprintf('%.4f', mi_value)]);
disp('   (Higher values indicate better registration alignment)');

% Metric 2: Structural Similarity Index (SSIM)
ssim_value = calculate_ssim(ct_norm(:,:,1), mri_norm(:,:,1));
disp(['2. Structural Similarity (SSIM): ', sprintf('%.4f', ssim_value)]);
disp('   (Range: -1 to 1, closer to 1 indicates better similarity)');

% Metric 3: Normalized Cross-Correlation (NCC)
ncc_value = calculate_ncc(ct_norm(:,:,1), mri_norm(:,:,1));
disp(['3. Normalized Cross-Correlation: ', sprintf('%.4f', ncc_value)]);
disp('   (Range: -1 to 1, closer to 1 indicates better correlation)');

% Metric 4: Dice Coefficient (Segmentation Overlap)
dice_value = calculate_dice_coefficient(ct_labels, mri_labels);
disp(['4. Dice Coefficient: ', sprintf('%.4f', dice_value)]);
disp('   (Range: 0 to 1, closer to 1 indicates better segmentation overlap)');

% Metric 5: Volume Statistics
[ct_vol_stats, mri_vol_stats] = calculate_volume_statistics(ct_3d, mri_3d, ct_labels, mri_labels);
disp(['5. Volume Statistics:']);
disp(['   CT Total Volume: ', sprintf('%.0f', ct_vol_stats.total_voxels), ' voxels']);
disp(['   MRI Total Volume: ', sprintf('%.0f', mri_vol_stats.total_voxels), ' voxels']);
disp(['   CT Segmented Regions: ', num2str(ct_vol_stats.num_regions)]);
disp(['   MRI Segmented Regions: ', num2str(mri_vol_stats.num_regions)]);
disp(['   Volume Overlap Ratio: ', sprintf('%.4f', ct_vol_stats.overlap_ratio)]);

disp('========================================');
disp(' ');

%% 7. Generate 3D Surfaces (Original + Segmented)
disp('Step 6: Generating 3D Surfaces...');

% Original surfaces
ct_smooth = smooth3(ct_3d, 'gaussian', [5 5 3]);
mri_smooth = smooth3(mri_3d, 'gaussian', [5 5 3]);

thresh_ct = graythresh(ct_smooth) * 0.7;
thresh_mri = graythresh(mri_smooth) * 0.7;

fv_ct = isosurface(ct_smooth, thresh_ct);
fv_mri = isosurface(mri_smooth, thresh_mri);

% Smooth surfaces
fv_ct = reducepatch(fv_ct, 0.5);
fv_mri = reducepatch(fv_mri, 0.5);

% Generate segmented surfaces for each tissue type
disp('  Generating segmented tissue surfaces...');

fv_ct_seg = cell(1, max(ct_labels(:)));
for i = 1:max(ct_labels(:))
    tissue_mask = (ct_labels == i);
    if sum(tissue_mask(:)) > 100  % Only if sufficient volume
        tissue_vol = double(tissue_mask);
        tissue_smooth = smooth3(tissue_vol, 'gaussian', [3 3 3]);
         fv_ct_seg{i} = isosurface(tissue_smooth, 0.5);
        if ~isempty(fv_ct_seg{i}.vertices)
            fv_ct_seg{i} = reducepatch(fv_ct_seg{i}, 0.3);
        end
    end
end

fv_mri_seg = cell(1, max(mri_labels(:)));
for i = 1:max(mri_labels(:))
    tissue_mask = (mri_labels == i);
    if sum(tissue_mask(:)) > 100
        tissue_vol = double(tissue_mask);
        tissue_smooth = smooth3(tissue_vol, 'gaussian', [3 3 3]);
        fv_mri_seg{i} = isosurface(tissue_smooth, 0.5);
        if ~isempty(fv_mri_seg{i}.vertices)
            fv_mri_seg{i} = reducepatch(fv_mri_seg{i}, 0.3);
        end
    end
end

%% 8. Launch Real-Time 3D Viewer with Segmentation
disp('Step 7: Launching Real-Time 3D Viewer with Segmentation...');

launch_realtime_viewer(ct_3d, mri_3d, fv_ct, fv_mri, ct_norm, mri_norm, ...
                       ct_segmented, mri_segmented, ct_labels, mri_labels, ...
                       fv_ct_seg, fv_mri_seg);

disp('=== Real-Time 3D Viewer with Segmentation Launched ===');
disp('Controls:');
disp('  - Left mouse: Rotate');
disp('  - Right mouse: Pan');
disp('  - Scroll wheel: Zoom');
disp('  - Use UI controls for transparency, view modes, segmentation display');
%%
% Metric 6: Peak Signal-to-Noise Ratio (PSNR)
ct_slice  = ct_norm(:,:,1);
mri_slice = mri_norm(:,:,1);
psnr_value = psnr(ct_slice, mri_slice, 256);
disp(['6. PSNR (Peak Signal-to-Noise Ratio): ', sprintf('%.4f', psnr_value), ' dB']);
disp('   (Higher dB = better image quality and alignment)');


% Metric 7: Mean Squared Error (MSE)
mse_value = calculate_mse(ct_norm(:,:,1), mri_norm(:,:,1));
disp(['7. Mean Squared Error (MSE): ', sprintf('%.6f', mse_value)]);
disp('   (Closer to 0 = better registration accuracy)');

% Metric 8: Jaccard Index (Segmentation Similarity)
jaccard_value = calculate_jaccard(ct_labels, mri_labels);
disp(['8. Jaccard Index: ', sprintf('%.4f', jaccard_value)]);
disp('   (Range: 0 to 1, closer to 1 = better segmentation overlap)');

%% ---- Helper Function: PSNR ----
% DELETE THIS - no longer needed
% DELETE THIS - no longer needed
function psnr_val = calculate_psnr(img1, img2)
    mse = mean((img1(:) - img2(:)).^2);
    if mse == 0
        psnr_val = Inf;
    else
        psnr_val = 10 * log10(1 / mse);
    end
end

%% ---- Helper Function: MSE ----
function mse_val = calculate_mse(img1, img2)
    mse_val = mean((img1(:) - img2(:)).^2);
end

%% ---- Helper Function: Jaccard Index ----
function jaccard_val = calculate_jaccard(labels1, labels2)
    try
        bin1 = labels1 > 0;
        bin2 = labels2 > 0;
        intersection = sum(bin1(:) & bin2(:));
        union_val    = sum(bin1(:) | bin2(:));
        if union_val == 0
            jaccard_val = 0;
        else
            jaccard_val = intersection / union_val;
        end
    catch
        jaccard_val = 0;
    end
end