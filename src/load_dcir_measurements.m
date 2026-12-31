function T = load_dcir_measurements(file)
%LOAD_DCIR_MEASUREMENTS Read the pulse-test summary CSV and return one clean row per cell.
%   Expected columns: OCV, battery_number, dcir_1, dcir_2, dcir_3, temp, Avg, note
%   Cleaning rules (each one is reported in the printed summary of fit_dcir):
%     1. A pulse value below 0.1 is taken as ohms and multiplied by 1000 (-> mOhm).
%     2. Rows noted "don't use" are dropped.
%     3. A missing pulse is skipped; the cell's mean uses the pulses present.
%     4. A cell tested more than once is averaged into one row.
%   Output columns: cell, ocv_V, temp_C, R_mOhm, repeat_mOhm (pulse std), n_tests
raw = readtable(file, 'VariableNamingRule', 'preserve');
pulses = [raw.dcir_1, raw.dcir_2, raw.dcir_3];
small = pulses < 0.1;                          % NaN < 0.1 is false, so NaN is kept
pulses(small) = pulses(small) * 1000;
note = string(raw.note);
note(ismissing(note)) = "";
keep = note ~= "don't use";

R_row  = mean(pulses, 2, 'omitnan');
sd_row = std(pulses, 0, 2, 'omitnan');
sd_row(isnan(sd_row)) = 0;

cellid = raw.battery_number(keep);
[cells, ~, idx] = unique(cellid);
avg = @(v) accumarray(idx, v(keep), [], @mean);
T = table(cells, avg(raw.OCV), avg(raw.temp), avg(R_row), avg(sd_row), accumarray(idx, 1), ...
    'VariableNames', {'cell', 'ocv_V', 'temp_C', 'R_mOhm', 'repeat_mOhm', 'n_tests'});
end
