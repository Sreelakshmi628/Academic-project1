function local_cleanup(tmr, fig)
    try
        stop(tmr);
        delete(tmr);
    catch
    end
    try
        delete(fig);
    catch
    end
end