%% Metric 3: Normalized Cross-Correlation
function ncc = calculate_ncc(img1, img2)
    % Normalize images
    img1 = img1(:) - mean(img1(:));
    img2 = img2(:) - mean(img2(:));
    
    % Calculate NCC
    ncc = sum(img1 .* img2) / sqrt(sum(img1.^2) * sum(img2.^2));
end