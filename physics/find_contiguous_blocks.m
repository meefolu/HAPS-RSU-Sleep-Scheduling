function blocks = find_contiguous_blocks(sleeping_cells)
%FIND_CONTIGUOUS_BLOCKS  Maximal contiguous blocks B(A_t) of sleeping RSUs, Sec. 2.2.
%
%   blocks = find_contiguous_blocks(sleeping_cells) returns an nb x 2 integer
%   matrix where each row [first_cell, last_cell] denotes a maximal run of
%   consecutive 1-based RSU indices in the sleeping set.

    cells = sort(unique(sleeping_cells(:)));
    if isempty(cells)
        blocks = zeros(0, 2);
        return;
    end
    breaks = find(diff(cells) > 1);
    first_idx = [cells(1); cells(breaks + 1)];
    last_idx  = [cells(breaks); cells(end)];
    blocks = [first_idx, last_idx];
end
