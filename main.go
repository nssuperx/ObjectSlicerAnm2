package main

import (
	"os"
	"text/template"
)

func main() {
	objectSlicerHlslBytes, err := os.ReadFile("objectSlicer.hlsl")
	if err != nil {
		panic(err)
	}

	tmpl, err := template.ParseFiles("objectSlicer_tmpl.lua")
	if err != nil {
		panic(err)
	}

	anm2, err := os.Create("objectSlicer.anm2")
	if err != nil {
		panic(err)
	}
	defer anm2.Close()

	err = tmpl.Execute(anm2, map[string]string{
		"ObjectSlicer": string(objectSlicerHlslBytes),
	})
	if err != nil {
		panic(err)
	}
}
