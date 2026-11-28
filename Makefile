.PHONY: build test install run zip clean

build:    ## Build build/Ondinha Player.app
	./build.sh

test:     ## Run the unit tests
	swift test

install:  ## Build and install into /Applications
	./build.sh install

run: build  ## Build and launch
	open "build/Ondinha Player.app"

zip:      ## Build the release zip
	./build.sh zip

clean:
	rm -rf build .build
