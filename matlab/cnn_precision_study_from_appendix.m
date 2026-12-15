clc; clear; close all;
rng(42);

%% ============================================================
% COMBINED CNN: FP64 | FP32 | INT8 | INT4
% Memory, error, accuracy, execution time and MAC analysis
%
% Input 28x28x1 -> Conv1(3 filters 3x3) -> ReLU -> MaxPool 2x2
%   -> Conv2(8 filters 3x3x3) -> ReLU -> MaxPool 2x2
%   -> Flatten(200) -> FC(10) -> Softmax
%
% INT8 / INT4 are SIMULATED (fake-quantization): weights, input and
% activations are quantized to the integer grid, then de-quantized so
% the same forward function can run them. Symmetric per-tensor scale.
% Requires MATLAB R2016b+ (local functions at end of script).
%% ============================================================

%% STEP 1: INPUT AND PARAMETERS (FP32 master copy)
I = single(rand(28,28));
K1 = single([ 1 0 -1;    1 0 -1; 1 0 -1]);
K2 = single([ 1 1 1;     0 0 0; -1 -1 -1]);
K3 = single([ 0 1 0;     1 -4 1; 0 1 0]);
kernels = cat(3,K1,K2,K3);
kernels2 = randn(3,3,3,8,'single');
num_classes = 10;
num_inputs = 200;
FC_weights = randn(num_classes,num_inputs,'single');
FC_bias     = zeros(num_classes,1,'single');
fprintf('\n========================================\n');
fprintf('   INPUT AND PARAMETER DETAILS\n');
fprintf('========================================\n');
fprintf('Input size      : %d x %d\n',size(I,1),size(I,2));
fprintf('Conv1 filters   : %d (3x3)\n',size(kernels,3));
fprintf('Conv2 filters   : %d (3x3x3)\n',size(kernels2,4));
fprintf('FC neurons      : %d\n',num_classes);
figure('Name','CNN Input');
imagesc(I); axis image; colormap(jet); colorbar;
title('28 x 28 Input Image'); xlabel('Column'); ylabel('Row');

%% STEP 2: BUILD PARAMETER SETS FOR EACH PRECISION
names    = {'FP64','FP32','INT8','INT4'};
bits     = [64 32 8 4];
actBits = [0 0 8 4];             % 0 = no activation quantization
nP       = numel(names);
P = cell(1,nP);
P{1} = struct('I',double(I),'k1',double(kernels),'k2',double(kernels2), ...
               'W',double(FC_weights),'b',double(FC_bias));
P{2} = struct('I',I,'k1',kernels,'k2',kernels2,'W',FC_weights,'b',FC_bias);
for p = 3:4
     P{p} = struct('I',fake_quant(I,bits(p)), ...
                   'k1',fake_quant(kernels,bits(p)), ...
                   'k2',fake_quant(kernels2,bits(p)), ...
                   'W', fake_quant(FC_weights,bits(p)), ...
                   'b', FC_bias);   % bias kept in FP32 (typical practice)
end

%% STEP 3: RUN CNN IN ALL PRECISIONS (with timing)
nRuns = 5;
R = cell(1,nP);
t = zeros(1,nP);
fprintf('\n========================================\n');
fprintf('    RUNNING CNN IN ALL PRECISIONS\n');
fprintf('========================================\n');
for p = 1:nP
    R{p} = cnn_forward(P{p}.I,P{p}.k1,P{p}.k2,P{p}.W,P{p}.b,actBits(p)); % warm-up
    tic;
    for r = 1:nRuns

           R{p} = cnn_forward(P{p}.I,P{p}.k1,P{p}.k2,P{p}.W,P{p}.b,actBits(p));
      end
      t(p) = toc/nRuns;
      fprintf('%-5s done | data type: %-6s | avg time: %.6f s\n', ...
           names{p},class(R{p}.fc),t(p));
end

%% STEP 4: LAYER OUTPUT DIMENSIONS (from FP32 run)
r32 = R{2};
fprintf('\n--- LAYER OUTPUT SIZES ---\n');
fprintf('Conv1   : %s\n',mat2str(size(r32.conv1)));
fprintf('ReLU1   : %s\n',mat2str(size(r32.relu1)));
fprintf('Pool1   : %s\n',mat2str(size(r32.pool1)));
fprintf('Conv2   : %s\n',mat2str(size(r32.conv2)));
fprintf('ReLU2   : %s\n',mat2str(size(r32.relu2)));
fprintf('Pool2   : %s\n',mat2str(size(r32.pool2)));
fprintf('Flatten : %s\n',mat2str(size(r32.flatten)));
fprintf('FC      : %s\n',mat2str(size(r32.fc)));
fprintf('Softmax : %s\n',mat2str(size(r32.probabilities)));

%% STEP 5: FEATURE MAP DISPLAYS (FP32)
figure('Name','FP32 Conv1');
for k = 1:size(r32.conv1,3)
    subplot(1,3,k); imagesc(r32.conv1(:,:,k)); axis image; colorbar;
    title(['Conv1 Map ',num2str(k)]);
end
figure('Name','FP32 Pool1');
for k = 1:size(r32.pool1,3)
    subplot(1,3,k); imagesc(r32.pool1(:,:,k)); axis image; colorbar;
    title(['Pool1 Map ',num2str(k)]);
end
figure('Name','FP32 Pool2');
for k = 1:size(r32.pool2,3)
    subplot(2,4,k); imagesc(r32.pool2(:,:,k)); axis image; colorbar;
    title(['Pool2 Map ',num2str(k)]);
end

%% STEP 6: PREDICTIONS
fprintf('\n========================================\n');
fprintf('    PREDICTION COMPARISON\n');
fprintf('========================================\n');
fprintf('%-6s %-10s %-14s %-12s\n','FORMAT','CLASS','CONFIDENCE','PROB SUM');
for p = 1:nP
    fprintf('%-6s %-10d %-14.8f %-12.8f\n',names{p}, ...
        R{p}.predicted_class,double(R{p}.confidence), ...
        double(sum(R{p}.probabilities)));
end
prob_all = zeros(num_classes,nP);
for p = 1:nP
    prob_all(:,p) = double(R{p}.probabilities);
end
figure('Name','Softmax Probabilities');
bar(prob_all); legend(names); grid on;
xlabel('Class'); ylabel('Probability');
title('Softmax Probabilities - All Precisions');

%% STEP 7: LAYER-WISE ERROR VS FP64 REFERENCE
ref = R{1};
fields = {'conv1','relu1','pool1','conv2','relu2','pool2', ...
          'flatten','fc','probabilities'};
fprintf('\n========================================\n');
fprintf('    MAX ABS ERROR vs FP64 (layer-wise)\n');
fprintf('========================================\n');
fprintf('%-14s','LAYER');
for p = 2:nP, fprintf('%-16s',names{p}); end
fprintf('\n');
for f = 1:numel(fields)
    fprintf('%-14s',fields{f});
    for p = 2:nP
        d = abs(double(R{p}.(fields{f})) - ref.(fields{f}));
        fprintf('%-16.6g',max(d(:)));
    end
    fprintf('\n');
end
% Output-level error summary
fc_max = zeros(1,nP); fc_mean = zeros(1,nP);
pr_max = zeros(1,nP); cosine = ones(1,nP);
for p = 1:nP

    d = abs(double(R{p}.fc) - ref.fc);
    fc_max(p) = max(d); fc_mean(p) = mean(d);
    dp = abs(double(R{p}.probabilities) - ref.probabilities);
    pr_max(p) = max(dp);
    a = double(R{p}.fc); b = ref.fc;
    cosine(p) = (a'*b)/(norm(a)*norm(b));
end
figure('Name','Output Error vs FP64');
bar([fc_mean(2:end); fc_max(2:end)]');
set(gca,'XTickLabel',names(2:end)); legend('Mean FC error','Max FC error');
ylabel('Absolute error'); title('FC Output Error vs FP64'); grid on;

%% STEP 8: QUANTIZATION ERROR ON FLATTENED VECTOR (INT8 / INT4)
x = r32.flatten;
mx = max(abs(x(:)));
qerr = zeros(2,2); % rows: INT8, INT4 ; cols: max, mean
for q = 1:2
    nb = [8 4]; qmax = 2^(nb(q)-1)-1;
    if mx == 0, s = single(1); else, s = mx/single(qmax); end
    xi = max(-qmax,min(qmax,round(x/s)));
    e = abs(x - single(xi)*s);
    qerr(q,:) = [max(e(:)) mean(e(:))];
end
fprintf('\n========================================\n');
fprintf('   FLATTEN-VECTOR QUANTIZATION ERROR\n');
fprintf('========================================\n');
fprintf('%-8s %-16s %-16s\n','FORMAT','MAX ERROR','MEAN ERROR');
fprintf('%-8s %-16.8f %-16.8f\n','INT8',qerr(1,1),qerr(1,2));
fprintf('%-8s %-16.8f %-16.8f\n','INT4',qerr(2,1),qerr(2,2));
figure('Name','Quantization Error');
bar(qerr); set(gca,'XTickLabel',{'INT8','INT4'});
legend('Maximum Error','Mean Error'); ylabel('Absolute Error');
title('INT8 vs INT4 Quantization Error (flattened vector)'); grid on;

%% STEP 9: MEMORY ANALYSIS
n_I = numel(I);
n_w = numel(kernels) + numel(kernels2) + numel(FC_weights);
n_b = numel(FC_bias);
n_total = n_I + n_w + n_b;
mem_bytes = zeros(1,nP);
for p = 1:nP
    if p <= 2
          mem_bytes(p) = n_total*bits(p)/8;
    else
         % input + weights at low precision (INT4 packed 2 per byte),
         % bias stored as FP32
          mem_bytes(p) = ceil((n_I+n_w)*bits(p)/8) + n_b*4;
    end
end
fprintf('\n========================================\n');
fprintf('    MEMORY COMPARISON (input + parameters)\n');
fprintf('========================================\n');
fprintf('Total elements: %d (input %d, weights %d, bias %d)\n', ...
    n_total,n_I,n_w,n_b);
fprintf('%-6s %-8s %-14s %-10s %-14s\n', ...
    'FORMAT','BITS','BYTES','KB','vs FP32 (%)');
for p = 1:nP
    fprintf('%-6s %-8d %-14d %-10.4f %-14.2f\n',names{p},bits(p), ...
         mem_bytes(p),mem_bytes(p)/1024,(1-mem_bytes(p)/mem_bytes(2))*100);
end
figure('Name','Memory');
bar(mem_bytes/1024); set(gca,'XTickLabel',names);
ylabel('Memory (KB)'); title('Parameter Memory by Precision'); grid on;

%% STEP 10: EXECUTION TIME
fprintf('\n========================================\n');
fprintf('    EXECUTION TIME (avg of %d runs)\n',nRuns);
fprintf('========================================\n');
for p = 1:nP
    fprintf('%-6s : %.9f s\n',names{p},t(p));
end
fprintf(['NOTE: INT8/INT4 are simulated in floating point here, so their ' ...
    'time does NOT show real integer-hardware speedup.\n']);
figure('Name','Execution Time');
bar(t); set(gca,'XTickLabel',names); ylabel('Seconds');
title('Average Forward-Pass Time'); grid on;

%% STEP 11: MAC COUNT

MAC_conv1 = 26*26*3*3*3*1;
MAC_conv2 = 11*11*8*3*3*3;
MAC_FC    = 200*10;
total_MACs = MAC_conv1 + MAC_conv2 + MAC_FC;
total_outputs = 26*26*3 + 11*11*8 + 10;
total_additions = total_MACs - total_outputs;
fprintf('\n========================================\n');
fprintf('   MAC COUNT ANALYSIS\n');
fprintf('========================================\n');
fprintf('Conv1 MACs : %d\n',MAC_conv1);
fprintf('Conv2 MACs : %d\n',MAC_conv2);
fprintf('FC MACs    : %d\n',MAC_FC);
fprintf('TOTAL MACs : %d (%.3f K)\n',total_MACs,total_MACs/1000);
fprintf('Multiplications : %d\n',total_MACs);
fprintf('Additions       : %d\n',total_additions);
fprintf('MAC count is identical for FP64, FP32, INT8 and INT4.\n');

%% STEP 12: ACCURACY (single image only)
actual_class = 1;    % <-- replace with the real label if you have one
fprintf('\n========================================\n');
fprintf('    SINGLE-IMAGE CORRECTNESS & AGREEMENT\n');
fprintf('========================================\n');
fprintf('Actual class (placeholder): %d\n',actual_class);
fprintf('%-6s %-10s %-14s %-18s %-12s\n', ...
    'FORMAT','PRED','CORRECT(%)','MATCHES FP64?','FC COSINE');
for p = 1:nP
    fprintf('%-6s %-10d %-14.2f %-18s %-12.6f\n',names{p}, ...
        R{p}.predicted_class,100*(R{p}.predicted_class==actual_class), ...
        string_yesno(R{p}.predicted_class==ref.predicted_class),cosine(p));
end
fprintf('NOTE: Single-image correctness is not test accuracy.\n');

%% STEP 13: FINAL SUMMARY TABLE
fprintf('\n========================================\n');
fprintf('    FINAL SUMMARY\n');
fprintf('========================================\n');
fprintf('%-6s %-6s %-12s %-12s %-14s %-12s\n', ...
    'FORMAT','BITS','MEM(bytes)','TIME(s)','MAX FC ERR','PRED');
for p = 1:nP
    fprintf('%-6s %-6d %-12d %-12.6f %-14.6g %-12d\n',names{p},bits(p), ...
        mem_bytes(p),t(p),fc_max(p),R{p}.predicted_class);
end
fprintf('\nTotal MAC count: %d\n',total_MACs);
fprintf(['\nNOTE: Untrained demonstration CNN with random input and ' ...
    'random weights. Predicted classes carry no real meaning.\n']);
fprintf('All stages completed.\n');

%% ============================================================
% LOCAL FUNCTIONS
%% ============================================================
function s = string_yesno(tf)
    if tf, s = 'YES'; else, s = 'NO'; end
end
function y = fake_quant(x,nbits)
    % Symmetric per-tensor quantization to signed nbits, then de-quantize.
    qmax = 2^(nbits-1)-1;                 % INT8: 127, INT4: 7
    m = max(abs(x(:)));
    if m == 0
        y = x; return;
    end
    s = m/cast(qmax,'like',x);
    q = max(-qmax,min(qmax,round(x/s)));
    y = q*s;
end
function result = cnn_forward(I,kernels,kernels2,FC_weights,FC_bias,actBits)
    % actBits = 0 -> no activation quantization; otherwise fake-quantize
    % activations after each ReLU/pool stage.
    if nargin < 6, actBits = 0; end
    aq = @(z) z;
    if actBits > 0, aq = @(z) fake_quant(z,actBits); end
      pool_size = 2; stride = 2;
      %% CONV 1
      [H,W] = size(I);
      ks = 3;
      nf = size(kernels,3);
      oH = H-ks+1; oW = W-ks+1;
      conv1 = zeros(oH,oW,nf,'like',I);
      for k = 1:nf

          K = kernels(:,:,k);
          for i = 1:oH
              for j = 1:oW
                   reg = I(i:i+ks-1,j:j+ks-1);
                   pr = reg.*K;
                   conv1(i,j,k) = sum(pr(:));
              end
          end
      end
      %% RELU 1
      relu1 = aq(max(cast(0,'like',I),conv1));
      %% POOL 1
      [H1,W1,C1] = size(relu1);
      pH = floor((H1-pool_size)/stride)+1;
      pW = floor((W1-pool_size)/stride)+1;
      pool1 = zeros(pH,pW,C1,'like',I);
      for k = 1:C1
          for i = 1:pH
              for j = 1:pW
                   r = (i-1)*stride+1; c = (j-1)*stride+1;
                   reg = relu1(r:r+pool_size-1,c:c+pool_size-1,k);
                   pool1(i,j,k) = max(reg(:));
              end
          end
      end
      %% CONV 2
      [H2,W2,~] = size(pool1);
      nf2 = size(kernels2,4);
      o2H = H2-ks+1; o2W = W2-ks+1;
      conv2 = zeros(o2H,o2W,nf2,'like',I);
      for k = 1:nf2
          K = kernels2(:,:,:,k);
          for i = 1:o2H
              for j = 1:o2W
                  reg = pool1(i:i+ks-1,j:j+ks-1,:);
                  pr = reg.*K;
                  conv2(i,j,k) = sum(pr(:));
              end
          end
      end
      %% RELU 2
      relu2 = aq(max(cast(0,'like',I),conv2));
      %% POOL 2
      [H3,W3,C3] = size(relu2);
      p2H = floor((H3-pool_size)/stride)+1;
      p2W = floor((W3-pool_size)/stride)+1;
      pool2 = zeros(p2H,p2W,C3,'like',I);
      for k = 1:C3
          for i = 1:p2H
              for j = 1:p2W
                   r = (i-1)*stride+1; c = (j-1)*stride+1;
                   reg = relu2(r:r+pool_size-1,c:c+pool_size-1,k);
                   pool2(i,j,k) = max(reg(:));
              end
          end
      end
      %% FLATTEN, FC, SOFTMAX
      flat = pool2(:);
      fc = FC_weights*flat + FC_bias;
      ev = exp(fc-max(fc));
      probs = ev./sum(ev);
      [conf,cls] = max(probs);
      result = struct('conv1',conv1,'relu1',relu1,'pool1',pool1, ...
          'conv2',conv2,'relu2',relu2,'pool2',pool2,'flatten',flat, ...
          'fc',fc,'probabilities',probs,'confidence',conf,'predicted_class',cls);
end
