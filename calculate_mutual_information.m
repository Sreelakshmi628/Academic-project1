%% ========== METRIC CALCULATION FUNCTIONS ==========

%% Metric 1: Mutual Information
function mi = calculate_mutual_information(img1, img2)
    % Normalize images to 0-255 range
    img1 = uint8(mat2gray(img1) * 255);
    img2 = uint8(mat2gray(img2) * 255);
    
    % Calculate joint histogram
    joint_hist = zeros(256, 256);
    for i = 1:numel(img1)
        joint_hist(img1(i)+1, img2(i)+1) = joint_hist(img1(i)+1, img2(i)+1) + 1;
    end
    joint_hist = joint_hist / sum(joint_hist(:));
    
    % Calculate marginal distributions
    p1 = sum(joint_hist, 2);
    p2 = sum(joint_hist, 1);
    
    % Calculate mutual information
    mi = 0;
    for i = 1:256
        for j = 1:256
            if joint_hist(i,j) > 0
                mi = mi + joint_hist(i,j) * log2(joint_hist(i,j) / (p1(i) * p2(j)));
            end
        end
    end
end






