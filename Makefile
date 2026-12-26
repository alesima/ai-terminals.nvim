.PHONY: test
test:
	nvim --headless -u NONE --noplugin --cmd "set rtp+=." -c "luafile tests/run.lua"
