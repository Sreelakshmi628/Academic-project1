%% Metric 4: Dice Coefficient
function dice = calculate_dice_coefficient(labels1, labels2)
    % Binarize labels
    mask1 = labels1 > 0;
    mask2 = labels2 > 0;
    
    % Calculate intersection and union
    intersection = sum(mask1(:) & mask2(:));
    sum1 = sum(mask1(:));
    sum2 = sum(mask2(:));
    
    % Dice coefficient
    dice = (2 * intersection) / (sum1 + sum2);
end