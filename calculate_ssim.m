%% Metric 2: Structural Similarity Index
function ssim_val = calculate_ssim(img1, img2)
    % Constants for stability
    C1 = (0.01)^2;
    C2 = (0.03)^2;
    
    % Mean values
    mu1 = mean(img1(:));
    mu2 = mean(img2(:));
    
    % Variances and covariance
    var1 = var(img1(:));
    var2 = var(img2(:));
    covar = mean((img1(:) - mu1) .* (img2(:) - mu2));
    
    % SSIM calculation
    ssim_val = ((2*mu1*mu2 + C1) * (2*covar + C2)) / ...
               ((mu1^2 + mu2^2 + C1) * (var1 + var2 + C2));
end
