TARGET:=tfww
TEST:=test/approve
SRCS=$(shell git ls-files src/* )

.DEFAULT_GOAL := build

.PHONY : setup
setup :
	bundle config set --local path 'vendor/bundle'
	bundle install

.PHONY : build
build : $(TARGET)

$(TARGET): $(SRCS) bashly-settings.yml Gemfile.lock
	bundle exec bashly generate --upgrade

.PHONY: all
all: clean build test

.PHONY: clean
clean:
	git clean -x -f

.PHONY: test
test: $(TEST) $(TARGET)
	CI=1 $(TEST)

